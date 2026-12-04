class ZakatController < ApplicationController
  def show
    @result = Zakat::Calculator.new(user: Current.user).result
  end

  def monthly_breakdown
    @points = Zakat::MonthlyBreakdown.new(Zakat::Calculator.new(user: Current.user)).points
  end
end
