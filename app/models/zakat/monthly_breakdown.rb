class Zakat::MonthlyBreakdown
  MONTHS = 12

  Point = Data.define(:month, :net_wealth, :nisab, :met_nisab, :estimated_zakat)

  def initialize(calculator)
    @calculator = calculator
  end

  def points
    @points ||= month_ends.map { |date| point_for(date) }
  end

  private
    attr_reader :calculator

    def month_ends
      as_of = calculator.as_of
      (0...MONTHS).map { |n| (as_of.beginning_of_month - n.months).end_of_month }
                  .map { |d| [ d, as_of ].min }
                  .reverse
    end

    def point_for(date)
      sub_result = Zakat::Calculator.new(user: calculator.user, as_of: date).result
      nisab_amount = sub_result.nisab&.amount
      met = nisab_amount && sub_result.net_wealth >= nisab_amount
      estimated = met ? (sub_result.net_wealth * sub_result.rate.percent).round(2) : 0.to_d

      Point.new(
        month: date,
        net_wealth: sub_result.net_wealth,
        nisab: nisab_amount,
        met_nisab: met || false,
        estimated_zakat: estimated
      )
    end
end
