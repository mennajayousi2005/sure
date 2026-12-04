class Zakat::Nisab
  GOLD_GRAMS = 85
  SILVER_GRAMS = 595

  Amount = Data.define(:amount)

  def initialize(setting, family)
    @setting = setting
    @family = family
  end

  def at(date, currency)
    grams = setting.nisab_standard == "gold" ? GOLD_GRAMS : SILVER_GRAMS
    price = ZakatMetalPrice.latest_for(family: family, metal: setting.nisab_standard, currency: currency, as_of: date)
    return nil if price.nil?

    Amount.new(amount: grams * price.price_per_gram)
  end

  private
    attr_reader :setting, :family
end