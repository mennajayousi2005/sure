class Zakat::Rate
  LUNAR_PERCENT = BigDecimal("0.025")
  LUNAR_DAYS = 354
  SOLAR_DAYS = 365
  SOLAR_PERCENT = (LUNAR_PERCENT * SOLAR_DAYS / LUNAR_DAYS).round(6)

  def initialize(setting)
    @setting = setting
  end

  def percent
    setting.year_type == "solar" ? SOLAR_PERCENT : LUNAR_PERCENT
  end

  def hawl_days
    setting.year_type == "solar" ? SOLAR_DAYS : LUNAR_DAYS
  end

  private
    attr_reader :setting
end
