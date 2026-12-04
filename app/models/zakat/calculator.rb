# Adds up one user's zakatable wealth on a date and applies the Zakat rules.
# Nothing is stored: the answer is read from account balances on every call,
# so adding, editing, deleting or importing past entries changes it as soon as
# the account's balances are rebuilt.
class Zakat::Calculator
  AssetLine = Data.define(:account, :balance, :treatment, :zakatable_amount, :excluded_reason)
  DebtLine = Data.define(:account, :balance, :deduction, :deducted_amount, :excluded_reason)

  attr_reader :user, :as_of

  def initialize(user:, as_of: Date.current)
    @user = user
    @as_of = as_of
  end

  def result
    @result ||= build_result
  end

  def setting
    @setting ||= ZakatSetting.for(user)
  end

  def currency
    user.family.primary_currency_code
  end

  private
    def build_result
      asset_lines = accounts.reject(&:liability?).map { |account| asset_line(account) }
      debt_lines = accounts.select(&:liability?).map { |account| debt_line(account) }

      zakatable_assets = asset_lines.sum { |line| line.zakatable_amount.to_d }
      deductions = debt_lines.sum { |line| line.deducted_amount.to_d }
      net_wealth = [ zakatable_assets - deductions, 0 ].max
      nisab = Zakat::Nisab.new(setting, user.family).at(as_of, currency)
      rate = Zakat::Rate.new(setting)

      Zakat::Result.new(
        as_of: as_of,
        currency: currency,
        asset_lines: asset_lines,
        debt_lines: debt_lines,
        zakatable_assets: zakatable_assets,
        deductions: deductions,
        net_wealth: net_wealth,
        nisab: nisab,
        rate: rate,
        amount_due: amount_due(net_wealth, nisab, rate)
      )
    end

    # Zakat is an individual duty, so only accounts the user owns or chose to
    # count in their own finances are included.
    def accounts
      @accounts ||= user.finance_accounts.visible.includes(:accountable, :zakat_account_setting).to_a
    end

    def asset_line(account)
      return asset_left_out(account, :excluded_by_user) if setting.excluded?(account)

      balance = balances[account.id]
      return asset_left_out(account, :missing_balance) if balance.nil?

      treatment = classifier.treatment_for(account)
      return asset_left_out(account, :needs_review, balance: balance, treatment: treatment) if treatment.needs_review

      amount = convert(balance * treatment.ratio, account)
      return asset_left_out(account, :missing_exchange_rate, balance: balance, treatment: treatment) if amount.nil?

      AssetLine.new(account: account, balance: balance, treatment: treatment, zakatable_amount: amount, excluded_reason: nil)
    end

    def asset_left_out(account, reason, balance: nil, treatment: nil)
      AssetLine.new(account: account, balance: balance, treatment: treatment, zakatable_amount: 0, excluded_reason: reason)
    end

    def debt_line(account)
      return debt_left_out(account, :excluded_by_user) if setting.excluded?(account)

      balance = balances[account.id]
      return debt_left_out(account, :missing_balance) if balance.nil?

      deduction = debt_deduction.for(account, balance: balance)
      amount = convert(deduction.amount, account)
      return debt_left_out(account, :missing_exchange_rate, balance: balance, deduction: deduction) if amount.nil?

      reason = :needs_input if deduction.needs_input
      DebtLine.new(account: account, balance: balance, deduction: deduction, deducted_amount: amount, excluded_reason: reason)
    end

    def debt_left_out(account, reason, balance: nil, deduction: nil)
      DebtLine.new(account: account, balance: balance, deduction: deduction, deducted_amount: 0, excluded_reason: reason)
    end

    def amount_due(net_wealth, nisab, rate)
      return if nisab.nil?
      return 0.to_d if net_wealth < nisab.amount

      (net_wealth * rate.percent).round(2)
    end

    # The latest stored balance on or before the Zakat date for every account,
    # read in one query.
    def balances
      @balances ||= Balance.joins(:account)
        .where(account_id: accounts.map(&:id), date: ..as_of)
        .where("balances.currency = accounts.currency")
        .select("DISTINCT ON (balances.account_id) balances.account_id, balances.end_balance")
        .order("balances.account_id, balances.date DESC")
        .to_h { |balance| [ balance.account_id, balance.end_balance ] }
    end

    # Never converts at 1:1: an amount without a rate for the date is left out
    # and reported instead.
    def convert(amount, account)
      return amount.to_d if account.currency == currency

      Money.new(amount, account.currency).exchange_to(currency, date: as_of).amount
    rescue Money::ConversionError
      nil
    end

    def classifier
      @classifier ||= Zakat::Classifier.new(setting)
    end

    def debt_deduction
      @debt_deduction ||= Zakat::DebtDeduction.new(setting)
    end
end
