# How much of a debt is taken off zakatable wealth (decision 5 in docs/zakat.md).
# By default only what falls due within the next twelve months is deducted,
# following the net assets method of AAOIFI Shari'ah Standard No. 35.
class Zakat::DebtDeduction
  MONTHS_DUE = 12

  Result = Data.define(:amount, :rule_key, :needs_input)

  def initialize(setting)
    @setting = setting
  end

  # balance is what is owed on the account on the Zakat date, in the account's currency.
  def for(account, balance:)
    owed = [ balance.to_d, 0 ].max

    return result(0, :debt_not_deducted) if setting.debt_no_deduction?
    return result(owed, :debt_full_balance) if setting.debt_full_balance?
    return result(owed, :credit_card_due) if account.accountable.is_a?(CreditCard)

    due_within_year(account, owed)
  end

  private
    attr_reader :setting

    def due_within_year(account, owed)
      entered = account.zakat_account_setting&.annual_due_amount
      return result([ entered, owed ].min, :debt_annual_due_entered) if entered

      yearly = yearly_loan_payments(account)
      return result([ yearly, owed ].min, :loan_twelve_payments) if yearly

      result(0, :debt_needs_input, needs_input: true)
    end

    def yearly_loan_payments(account)
      return unless account.accountable.is_a?(Loan)

      payment = account.accountable.monthly_payment
      payment.amount * MONTHS_DUE if payment
    end

    def result(amount, rule_key, needs_input: false)
      Result.new(amount: amount.to_d, rule_key: rule_key, needs_input: needs_input)
    end
end
