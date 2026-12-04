require "test_helper"

# End to end, with no stubs: real entries, balances rebuilt by Sure's own
# materializer, a real metal price. Shows that adding an entry in an earlier
# month changes the Zakat on the next read.
class Zakat::RecalculationTest < ActiveSupport::TestCase
  setup do
    @family = Family.create!(name: "Zakat family", currency: "USD")
    @user = @family.users.create!(
      email: "zakat-#{SecureRandom.hex(4)}@example.com", password: "password123!", first_name: "Amina", last_name: "Test", role: :admin
    )
    @account = @family.accounts.create!(
      name: "Savings", balance: 40_000, currency: "USD", owner: @user, accountable: Depository.new, status: "active"
    )
    @start = Date.current - 730
    @account.entries.create!(
      name: "Opening balance", date: @start, amount: 40_000, currency: "USD",
      entryable: Valuation.new(kind: "opening_anchor")
    )
    @family.zakat_metal_prices.create!(metal: "gold", date: @start, currency: "USD", price_per_gram: 300) # nisab 25,500
    rebuild_balances
  end

  test "a full year above nisab makes Zakat due on the anniversary" do
    result = Zakat::Calculator.new(user: @user).result

    assert_equal :due, result.status
    assert_equal 40_000, result.wealth_due
    assert_equal 1_000, result.amount_due
    assert_equal @start + 2 * 354, result.due_on
  end

  test "an expense added in an earlier month updates the result and the monthly breakdown" do
    six_months_ago = Date.current - 180
    before = Zakat::MonthlyBreakdown.new(Zakat::Calculator.new(user: @user)).points
    assert before.all?(&:met_nisab)

    @account.entries.create!(
      name: "Large expense", date: six_months_ago, amount: 30_000, currency: "USD", entryable: Transaction.new
    )
    rebuild_balances

    result = Zakat::Calculator.new(user: @user).result
    assert_equal 10_000, result.net_wealth
    assert_equal :below_nisab, result.status
    assert_equal 0, result.amount_due

    after = Zakat::MonthlyBreakdown.new(Zakat::Calculator.new(user: @user)).points
    month_before_expense = after.find { |p| p.month.end_of_month < six_months_ago }
    month_after_expense = after.last
    assert month_before_expense.met_nisab
    assert_equal 1_000, month_before_expense.estimated_zakat
    assert_not month_after_expense.met_nisab
    assert_equal 0, month_after_expense.estimated_zakat
  end

  test "deleting that expense brings the Zakat back" do
    entry = @account.entries.create!(
      name: "Large expense", date: Date.current - 180, amount: 30_000, currency: "USD", entryable: Transaction.new
    )
    rebuild_balances
    assert_equal :below_nisab, Zakat::Calculator.new(user: @user).result.status

    entry.destroy!
    rebuild_balances
    assert_equal :due, Zakat::Calculator.new(user: @user).result.status
  end

  test "editing an earlier entry's amount and date updates the result and the months after it" do
    entry = @account.entries.create!(
      name: "Rent deposit", date: Date.current - 60, amount: 5_000, currency: "USD", entryable: Transaction.new
    )
    rebuild_balances
    assert_equal :due, Zakat::Calculator.new(user: @user).result.status

    entry.update!(amount: 30_000, date: Date.current - 200)
    rebuild_balances

    result = Zakat::Calculator.new(user: @user).result
    assert_equal 10_000, result.net_wealth
    assert_equal :below_nisab, result.status

    points = Zakat::MonthlyBreakdown.new(Zakat::Calculator.new(user: @user)).points
    moved_month = points.find { |p| p.month.end_of_month >= Date.current - 200 }
    assert_not moved_month.met_nisab
  end

  test "importing back-dated transactions from a CSV updates the result" do
    import = @family.imports.create!(
      type: "TransactionImport", account: @account, date_format: "%Y-%m-%d",
      date_col_label: "date", amount_col_label: "amount", name_col_label: "name",
      raw_file_str: "date,name,amount\n#{(Date.current - 150).iso8601},Car purchase,-20000\n#{(Date.current - 90).iso8601},Repairs,-10000\n"
    )
    import.generate_rows_from_csv
    import.reload.publish
    assert_equal "complete", import.reload.status
    rebuild_balances

    result = Zakat::Calculator.new(user: @user).result
    assert_equal 10_000, result.net_wealth
    assert_equal :below_nisab, result.status

    points = Zakat::MonthlyBreakdown.new(Zakat::Calculator.new(user: @user)).points
    assert points.find { |p| p.month.end_of_month < Date.current - 150 }.met_nisab
    assert_not points.last.met_nisab
  end

  test "marking the year as paid moves on to the next anniversary" do
    result = Zakat::Calculator.new(user: @user).result
    @user.zakat_payments.create!(due_on: result.due_on, paid_on: Date.current, amount: result.amount_due, currency: "USD")

    paid = Zakat::Calculator.new(user: @user).result
    assert_equal :paid, paid.status
    assert_nil paid.amount_due
    assert_equal result.due_on + 354, paid.hawl.next_due_on
  end

  test "the monthly page suggests what to set aside until the next anniversary" do
    result = Zakat::Calculator.new(user: @user).result
    @user.zakat_payments.create!(due_on: result.due_on, paid_on: Date.current, amount: result.amount_due, currency: "USD")

    plan = Zakat::MonthlyBreakdown.new(Zakat::Calculator.new(user: @user)).set_aside
    assert_equal result.due_on + 354, plan.target_date
    assert_equal 1_000, plan.expected
    assert_equal (1_000.to_d / plan.months).round(2), plan.monthly
  end

  test "a price entered today does not restart the year" do
    ZakatMetalPrice.where(family: @family).delete_all
    @family.zakat_metal_prices.create!(metal: "gold", date: Date.current, currency: "USD", price_per_gram: 300)

    result = Zakat::Calculator.new(user: @user).result
    assert_equal :due, result.status
    assert_equal @start, result.hawl.started_on
  end

  test "another family member does not see this user's accounts in their Zakat" do
    other = @family.users.create!(email: "other-#{SecureRandom.hex(4)}@example.com", password: "password123!", first_name: "O", last_name: "T", role: :member)

    result = Zakat::Calculator.new(user: other).result
    assert_empty result.asset_lines
    assert_equal 0, result.net_wealth
  end

  private
    def rebuild_balances
      @account.reload
      Balance::Materializer.new(@account, strategy: :forward).materialize_balances
    end
end
