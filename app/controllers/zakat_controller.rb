class ZakatController < ApplicationController
  include ZakatLocale

  def show
    calculator = Zakat::Calculator.new(user: Current.user)
    @setting = calculator.setting
    @result = calculator.result
    @timeline = Zakat::HawlTimeline.new(calculator)
    @other_nisab = other_nisab
  end

  def monthly_breakdown
    @breakdown = Zakat::MonthlyBreakdown.new(Zakat::Calculator.new(user: Current.user))
    @points = @breakdown.points
  end

  private
    # The nisab under the other metal, to point out the gap between the two
    # (decision 1): wealth between them owes Zakat under one and not the other.
    def other_nisab
      other = @setting.nisab_gold? ? "silver" : "gold"
      Zakat::Nisab.new(ZakatSetting.new(nisab_standard: other), Current.family).at(@result.as_of, @result.currency)
    end
end
