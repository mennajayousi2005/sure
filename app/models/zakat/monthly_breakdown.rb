# The last twelve months, one snapshot per month end (decision 12). Each month
# is calculated on its own from the balances, debts, prices and exchange rates
# of that day, so editing a past entry changes the months after it.
#
# A month's figure answers "what would Zakat be if the year ended on this
# day"; the months are not added together. The month that holds a hawl
# anniversary is flagged, because that is the one when Zakat actually falls due.
class Zakat::MonthlyBreakdown
  MONTHS = 12

  Point = Data.define(:month, :net_wealth, :nisab, :met_nisab, :estimated_zakat, :estimated_nisab, :anniversary)

  def initialize(calculator)
    @calculator = calculator
  end

  def points
    @points ||= month_ends.map { |date| point_for(date) }
  end

  def currency
    calculator.currency
  end

  SetAside = Data.define(:monthly, :months, :target_date, :expected)

  # Expected Zakat on the next anniversary spread over the months left until
  # then, as a savings suggestion. Nil when there is nothing to plan for.
  def set_aside
    result = calculator.result
    target = result.hawl&.next_due_on || result.hawl&.completes_on
    expected = result.projected_amount
    return if target.nil? || expected.nil? || !expected.positive? || target <= calculator.as_of

    months = [ ((target - calculator.as_of).to_i / 30.44).ceil, 1 ].max
    SetAside.new(monthly: (expected / months).round(2), months: months, target_date: target, expected: expected)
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
      snapshot = Zakat::Calculator.new(user: calculator.user, as_of: date, with_hawl: false).result
      nisab_amount = snapshot.nisab&.amount
      met = nisab_amount.present? && snapshot.net_wealth >= nisab_amount
      estimated = met ? (snapshot.net_wealth * snapshot.rate.percent).round(2) : 0.to_d

      Point.new(
        month: date,
        net_wealth: snapshot.net_wealth,
        nisab: nisab_amount,
        met_nisab: met,
        estimated_zakat: estimated,
        estimated_nisab: snapshot.nisab&.estimated || false,
        anniversary: anniversaries.find { |day| day.beginning_of_month == date.beginning_of_month }
      )
    end

    # Hawl anniversaries that fall inside the twelve months shown.
    def anniversaries
      @anniversaries ||= begin
        hawl = calculator.result.hawl
        start = hawl&.started_on
        if start
          days = calculator.result.rate.hawl_days
          first_month = month_ends.first.beginning_of_month
          (1..Zakat::Calculator::MAX_HISTORY_YEARS + 1).map { |n| start + n * days }
            .select { |day| day.between?(first_month, calculator.as_of.end_of_month) }
        else
          []
        end
      end
    end
end
