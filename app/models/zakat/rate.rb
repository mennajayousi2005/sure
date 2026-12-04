# The Zakat rate and the length of the Zakat year (decision 3 in docs/zakat.md).
class Zakat::Rate
  LUNAR_PERCENT = BigDecimal("0.025")
  LUNAR_DAYS = 354

  def initialize(setting)
    @setting = setting
  end

  def percent
    LUNAR_PERCENT
  end

  def hawl_days
    LUNAR_DAYS
  end

  private
    attr_reader :setting
end
