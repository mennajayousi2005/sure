require "test_helper"

class Zakat::HawlTest < ActiveSupport::TestCase
  NISAB = 25_500.to_d

  setup do
    @as_of = Date.new(2027, 3, 1)
  end

  # Builds one value per day ending on as_of, from [days, amount] segments.
  def wealth(*segments)
    total = segments.sum(&:first)
    start = @as_of - (total - 1)
    values = segments.flat_map { |count, amount| Array.new(count, amount.to_d) }
    values.each_with_index.to_h { |amount, index| [ start + index, amount ] }
  end

  def hawl(series, method: "hanafi", start_date: nil, nisab: NISAB)
    Zakat::Hawl.new(
      wealth_by_date: series,
      nisab_on: ->(_date) { nisab },
      method: method,
      days: 354,
      as_of: @as_of,
      start_date: start_date
    ).result
  end

  test "Hanafi: a dip below nisab mid-year does not break the year" do
    result = hawl(wealth([ 100, 30_000 ], [ 100, 15_000 ], [ 200, 40_000 ]))

    assert result.complete?
  end

  test "majority: a dip below nisab restarts the year" do
    series = wealth([ 100, 30_000 ], [ 100, 15_000 ], [ 200, 40_000 ])

    result = hawl(series, method: "majority")

    assert_equal :in_progress, result.state
    assert_equal @as_of - 199, result.started_on
    assert_equal @as_of - 199 + 354, result.completes_on
  end

  test "Hanafi: losing all wealth restarts the year" do
    result = hawl(wealth([ 100, 30_000 ], [ 100, 0 ], [ 200, 40_000 ]))

    assert_equal :in_progress, result.state
    assert_equal @as_of - 199, result.started_on
  end

  test "wealth received during the year joins the same year" do
    result = hawl(wealth([ 370, 30_000 ], [ 30, 35_000 ]))

    assert result.complete?
  end

  test "records shorter than a year cannot confirm the year" do
    assert_equal :insufficient_history, hawl(wealth([ 180, 30_000 ])).state
  end

  test "wealth below nisab today means no Zakat" do
    assert_equal :below_nisab, hawl(wealth([ 400, 10_000 ])).state
  end

  test "a start date chosen by the user is used" do
    start = @as_of - 100

    result = hawl(wealth([ 400, 30_000 ]), start_date: start)

    assert_equal :in_progress, result.state
    assert_equal start + 354, result.completes_on
  end

  test "majority with a chosen start date reports the day the year broke" do
    start = @as_of - 380
    series = wealth([ 100, 30_000 ], [ 50, 10_000 ], [ 250, 40_000 ])

    result = hawl(series, method: "majority", start_date: start)

    assert_equal :broken, result.state
    assert_equal @as_of - 299, result.broken_on
  end

  test "no price means no comparison with nisab" do
    assert_equal :below_nisab, hawl(wealth([ 400, 30_000 ]), nisab: nil).state
  end
end
