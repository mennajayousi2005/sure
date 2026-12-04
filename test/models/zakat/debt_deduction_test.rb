require "test_helper"

class Zakat::DebtDeductionTest < ActiveSupport::TestCase
  setup do
    @setting = ZakatSetting.new(user: users(:family_admin))
    @deduction = Zakat::DebtDeduction.new(@setting)
    @loan = accounts(:loan)
  end

  test "deducts the whole credit card balance" do
    result = @deduction.for(accounts(:credit_card), balance: 3_000)

    assert_equal 3_000, result.amount
    assert_equal :credit_card_due, result.rule_key
  end

  test "deducts twelve loan payments" do
    @loan.accountable.stubs(:monthly_payment).returns(Money.new(2_000, @loan.currency))

    result = @deduction.for(@loan, balance: 300_000)

    assert_equal 24_000, result.amount
    assert_equal :loan_twelve_payments, result.rule_key
  end

  test "never deducts more than the loan balance" do
    @loan.accountable.stubs(:monthly_payment).returns(Money.new(2_000, @loan.currency))

    assert_equal 10_000, @deduction.for(@loan, balance: 10_000).amount
  end

  test "asks for input when the loan payment is unknown" do
    @loan.accountable.stubs(:monthly_payment).returns(nil)

    result = @deduction.for(@loan, balance: 300_000)

    assert_equal 0, result.amount
    assert result.needs_input
  end

  test "uses the amount the user entered before the loan payment" do
    @loan.accountable.stubs(:monthly_payment).returns(Money.new(2_000, @loan.currency))
    ZakatAccountSetting.create!(account: @loan, annual_due_amount: 5_000)

    result = @deduction.for(@loan.reload, balance: 300_000)

    assert_equal 5_000, result.amount
    assert_equal :debt_annual_due_entered, result.rule_key
  end

  test "asks for input on another debt without an entered amount" do
    assert @deduction.for(accounts(:other_liability), balance: 800).needs_input
  end

  test "deducts nothing when the user chose no deduction" do
    @setting.debt_method = "no_deduction"

    assert_equal 0, @deduction.for(accounts(:credit_card), balance: 3_000).amount
  end

  test "deducts the whole balance when the user chose full balance" do
    @setting.debt_method = "full_balance"

    assert_equal 300_000, @deduction.for(@loan, balance: 300_000).amount
  end

  test "an overpaid card is not a debt" do
    assert_equal 0, @deduction.for(accounts(:credit_card), balance: -50).amount
  end
end
