# The share of net zakatable wealth paid each year (decision 3 in docs/zakat.md).
# 2.5% is due per lunar year. A solar year is about 11 days longer, so the rate
# is scaled to 2.577%, the figure AAOIFI Shari'ah Standard No. 35 uses.
class Zakat::Rate
  LUNAR_PERCENT = BigDecimal("0.025")
  SOLAR_PERCENT = BigDecimal("0.02577")
  LUNAR_DAYS = 354
  SOLAR_DAYS = 365

  def initialize(setting)
    @setting = setting
  end

  def percent
    solar? ? SOLAR_PERCENT : LUNAR_PERCENT
  end

  def hawl_days
    solar? ? SOLAR_DAYS : LUNAR_DAYS
  end

  def solar?
    setting.year_type == "solar"
  end

  private
    attr_reader :setting
end
