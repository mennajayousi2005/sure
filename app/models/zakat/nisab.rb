# The nisab on a date: 85 g of gold or 595 g of silver (decision 1) times the
# price per gram the user entered (decision 10).
#
# The latest price on or before the date is used. For dates before the first
# price the user ever entered, the earliest price stands in and the amount is
# marked as an estimate, so that entering a price today does not make the app
# believe the user's wealth only reached nisab today.
class Zakat::Nisab
  GOLD_GRAMS = 85
  SILVER_GRAMS = 595
  GRAMS = { "gold" => GOLD_GRAMS, "silver" => SILVER_GRAMS }.freeze
  STALE_AFTER_DAYS = 45

  Amount = Data.define(:amount, :metal, :grams, :price, :estimated) do
    def price_date
      price.date
    end

    def stale?(as_of)
      estimated || (as_of - price.date).to_i > STALE_AFTER_DAYS
    end
  end

  def initialize(setting, family)
    @setting = setting
    @family = family
  end

  def at(date, currency)
    metal = setting.nisab_standard
    price = ZakatMetalPrice.latest_for(family: family, metal: metal, currency: currency, as_of: date)
    estimated = false

    if price.nil?
      price = earliest_price(metal, currency)
      estimated = true
    end
    return nil if price.nil?

    Amount.new(amount: GRAMS.fetch(metal) * price.price_per_gram, metal: metal, grams: GRAMS.fetch(metal), price: price, estimated: estimated)
  end

  private
    attr_reader :setting, :family

    def earliest_price(metal, currency)
      @earliest ||= {}
      @earliest.fetch([ metal, currency ]) do
        @earliest[[ metal, currency ]] = ZakatMetalPrice.where(family: family, metal: metal, currency: currency).order(:date).first
      end
    end
end
