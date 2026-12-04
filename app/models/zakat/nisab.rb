# The Zakat threshold on a date, in a currency (decisions 1 and 10 in docs/zakat.md).
class Zakat::Nisab
  GOLD_GRAMS = 85
  SILVER_GRAMS = 595

  def initialize(setting, family)
    @setting = setting
    @family = family
  end

  # Returns nil when no metal price is known for the date.
  def at(date, currency)
    nil
  end

  private
    attr_reader :setting, :family
end
