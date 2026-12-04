# Fills in daily gold and silver prices per gram from market data (decision 10),
# so the nisab is known on every day of the hawl, not only on the day a price
# was typed in.
#
# Uses the Yahoo Finance provider Sure already ships (no API key): COMEX gold
# (GC=F) and silver (SI=F) front-month futures, quoted in USD per troy ounce,
# converted to grams and then to the family's currency with that day's
# exchange rate. Futures track the spot price closely; the small difference is
# disclosed as a limit in docs/zakat.md.
#
# Prices the user typed in are never overwritten.
class Zakat::MetalPriceImporter
  SYMBOLS = { "gold" => "GC=F", "silver" => "SI=F" }.freeze
  GRAMS_PER_TROY_OUNCE = BigDecimal("31.1034768")
  DEFAULT_DAYS = 400 # a lunar year, plus room for the previous anniversary

  Result = Data.define(:imported, :errors) do
    def success?
      imported.positive?
    end
  end

  def initialize(family, start_date: Date.current - DEFAULT_DAYS, end_date: Date.current, provider: Provider::YahooFinance.new)
    @family = family
    @start_date = start_date
    @end_date = end_date
    @provider = provider
  end

  def import
    errors = []
    rates = usd_rates(errors)
    rows = SYMBOLS.flat_map do |metal, symbol|
      prices_for(symbol, errors).filter_map do |price|
        rate = rate_on(rates, price.date)
        next if rate.nil?

        per_gram = (price.price.to_d / GRAMS_PER_TROY_OUNCE * rate).round(4)
        next unless per_gram.positive?

        { family_id: family.id, metal: metal, date: price.date, currency: currency,
          price_per_gram: per_gram, source: "market", created_at: Time.current, updated_at: Time.current }
      end
    end

    Result.new(imported: save(rows), errors: errors)
  end

  private
    attr_reader :family, :start_date, :end_date, :provider

    def currency
      family.primary_currency_code
    end

    def prices_for(symbol, errors)
      response = provider.fetch_security_prices(symbol: symbol, start_date: start_date, end_date: end_date)
      return response.data if response.success?

      errors << "#{symbol}: #{response.error&.message}"
      []
    end

    # USD -> family currency for each day; 1 when the family uses USD.
    def usd_rates(errors)
      return nil if currency == "USD"

      response = provider.fetch_exchange_rates(from: "USD", to: currency, start_date: start_date - 7, end_date: end_date)
      if response.success?
        response.data.to_h { |rate| [ rate.date, rate.rate.to_d ] }
      else
        errors << "USD/#{currency}: #{response.error&.message}"
        {}
      end
    end

    # The rate on the day, or the latest one before it (weekends, holidays).
    def rate_on(rates, date)
      return 1.to_d if rates.nil?

      rates[date] || rates.select { |day, _| day <= date }.max_by(&:first)&.last
    end

    # Upserts market prices, skipping any day where the user entered their own.
    def save(rows)
      return 0 if rows.empty?

      manual = family.zakat_metal_prices.where(source: "manual", currency: currency, date: start_date..end_date)
                     .pluck(:metal, :date).to_set
      rows = rows.reject { |row| manual.include?([ row[:metal], row[:date] ]) }
      return 0 if rows.empty?

      ZakatMetalPrice.upsert_all(rows, unique_by: :index_zakat_metal_prices_unique_per_day,
                                       update_only: %i[price_per_gram source])
      rows.size
    end
end
