require "test_helper"

class Zakat::MonthlyBreakdownTest < ActiveSupport::TestCase
  test "returns twelve months ending at the calculator's as_of date" do
    user = users(:family_admin)
    calculator = Zakat::Calculator.new(user: user, as_of: Date.new(2026, 6, 15))
    points = Zakat::MonthlyBreakdown.new(calculator).points

    assert_equal 12, points.size
    assert_equal Date.new(2026, 6, 15), points.last.month
    assert points.each_cons(2).all? { |a, b| a.month < b.month }
  end
end
