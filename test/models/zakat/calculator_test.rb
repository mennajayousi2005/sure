require "test_helper"

class Zakat::CalculatorTest < ActiveSupport::TestCase
  setup do
    @user = users(:family_admin)
    @cash = accounts(:depository)
    @card = accounts(:credit_card)
    Zakat::Nisab.any_instance.stubs(:at).returns(stub(amount: 25_500.to_d))
    stub_hawl(:complete)
  end

  def stub_hawl(state)
    Zakat::Hawl.any_instance.stubs(:result).returns(
      Zakat::Hawl::Result.new(state: state, started_on: nil, completes_on: nil, broken_on: nil)
    )
  end

  def calculate_with(balances)
    Zakat::Calculator.any_instance.stubs(:balances).returns(balances)
    Zakat::Calculator.new(user: @user).result
  end

  test "charges 2.5 percent when wealth is above nisab" do
    result = calculate_with(@cash.id => 30_000.to_d)

    assert_equal 30_000, result.net_wealth
    assert_equal 750, result.amount_due
    assert_equal :due, result.status
  end

  test "charges nothing below nisab" do
    result = calculate_with(@cash.id => 20_000.to_d)

    assert_equal 0, result.amount_due
    assert_equal :below_nisab, result.status
  end

  test "takes debts off before comparing with nisab" do
    result = calculate_with(@cash.id => 30_000.to_d, @card.id => 3_000.to_d)

    assert_equal 3_000, result.deductions
    assert_equal 27_000, result.net_wealth
    assert_equal 675, result.amount_due
  end

  test "Zakat is due on the full total, including wealth received during the year" do
    result = calculate_with(@cash.id => 35_000.to_d)

    assert_equal 875, result.amount_due
  end

  test "shows an estimate but nothing due while the hawl is running" do
    stub_hawl(:in_progress)

    result = calculate_with(@cash.id => 30_000.to_d)

    assert_nil result.amount_due
    assert_equal 750, result.projected_amount
    assert_equal :in_progress, result.status
  end

  test "gives no amount when no metal price is known" do
    Zakat::Nisab.any_instance.stubs(:at).returns(nil)

    result = calculate_with(@cash.id => 30_000.to_d)

    assert_nil result.amount_due
    assert_equal :missing_metal_price, result.status
  end

  test "leaves out an account the user excluded" do
    ZakatSetting.create!(user: @user, excluded_account_ids: [ @cash.id ])

    result = calculate_with(@cash.id => 30_000.to_d)
    line = result.asset_lines.find { |l| l.account == @cash }

    assert_equal :excluded_by_user, line.excluded_reason
    assert_equal 0, result.net_wealth
  end

  test "reports accounts without a stored balance instead of guessing" do
    result = calculate_with(@cash.id => 30_000.to_d)

    assert_includes result.warnings.fetch(:missing_balance), accounts(:investment)
    assert_equal 30_000, result.zakatable_assets
  end

  test "never sees accounts of another family" do
    other_family_ids = Account.where.not(family_id: @user.family_id).pluck(:id)

    result = calculate_with(@cash.id => 30_000.to_d)
    seen = (result.asset_lines + result.debt_lines).map { |l| l.account.id }

    assert_empty seen & other_family_ids
  end
end
