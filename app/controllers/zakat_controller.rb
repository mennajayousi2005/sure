class ZakatController < ApplicationController
  def show
    calculator = Zakat::Calculator.new(user: Current.user)
    @setting = calculator.setting
    @result = calculator.result
  end

  def monthly_breakdown
    @breakdown = Zakat::MonthlyBreakdown.new(Zakat::Calculator.new(user: Current.user))
    @points = @breakdown.points
  end
end
