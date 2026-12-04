require "test_helper"

class Zakat::HawlTimelineTest < ActiveSupport::TestCase
  setup do
    @family = Family.create!(name: "Timeline family", currency: "USD")
    @user = @family.users.create!(
      email: "timeline-#{SecureRandom.hex(4)}@example.com", password: "password123!", first_name: "T", last_name: "L", role: :admin
    )
    @account = @family.accounts.create!(
      name: "Savings", balance: 40_000, currency: "USD", owner: @user, accountable: Depository.new, status: "active"
    )
    @start = Date.current - 730
    @account.entries.create!(name: "Opening balance", date: @start, amount: 40_000, currency: "USD", entryable: Valuation.new(kind: "opening_anchor"))
    @family.zakat_metal_prices.create!(metal: "gold", date: @start, currency: "USD", price_per_gram: 300) # nisab 25,500
    rebuild_balances
  end

  test "when Zakat is due, shows the year that ended on the anniversary, every month above nisab" do
    timeline = timeline_for
    result = Zakat::Calculator.new(user: @user).result

    assert_equal :due, result.status
    assert_equal result.due_on, timeline.ends_on
    assert_equal result.due_on - 354, timeline.starts_on
    assert_equal 12, timeline.segments.size
    assert timeline.segments.all? { |segment| segment.state == :met }
    assert_nil timeline.today_percent
  end

  test "after paying, shows the running year with a today marker and months still to come" do
    result = Zakat::Calculator.new(user: @user).result
    @user.zakat_payments.create!(due_on: result.due_on, paid_on: Date.current, amount: result.amount_due, currency: "USD")

    timeline = timeline_for
    assert_equal result.due_on + 354, timeline.ends_on
    assert timeline.today_percent.between?(0, 100)
    assert timeline.segments.any? { |segment| segment.state == :upcoming }
    assert_equal timeline.months_elapsed, timeline.months_met
  end

  test "a month that ends below nisab is marked below" do
    result = Zakat::Calculator.new(user: @user).result
    @user.zakat_payments.create!(due_on: result.due_on, paid_on: Date.current, amount: result.amount_due, currency: "USD")
    @account.entries.create!(name: "Large expense", date: Date.current - 1, amount: 30_000, currency: "USD", entryable: Transaction.new)
    rebuild_balances

    current = timeline_for.segments.reject { |segment| segment.state == :upcoming }.last
    assert_equal :below, current.state
  end

  test "segments cover the year without gaps" do
    segments = timeline_for.segments
    segments.each_cons(2) { |a, b| assert_equal a.ends_on + 1, b.starts_on }
    assert_equal timeline_for.starts_on, segments.first.starts_on
  end

  test "nothing to draw without any records" do
    other = @family.users.create!(email: "empty-#{SecureRandom.hex(4)}@example.com", password: "password123!", first_name: "E", last_name: "M", role: :member)
    assert_not Zakat::HawlTimeline.new(Zakat::Calculator.new(user: other)).present?
  end

  private
    def timeline_for
      Zakat::HawlTimeline.new(Zakat::Calculator.new(user: @user))
    end

    def rebuild_balances
      @account.reload
      Balance::Materializer.new(@account, strategy: :forward).materialize_balances
    end
end
