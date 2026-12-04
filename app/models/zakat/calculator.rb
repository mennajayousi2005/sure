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
      nisab = nisab_on(as_of)
      rate = Zakat::Rate.new(setting)
      hawl = Zakat::Hawl.new(
        wealth_by_date: wealth_by_date(asset_lines, deductions, rate.hawl_days),
        nisab_on: ->(date) { nisab_on(date)&.amount },
        method: setting.hawl_method,
        days: rate.hawl_days,
        as_of: as_of,
        start_date: setting.hawl_start_date
      ).result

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
        hawl: hawl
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

    def nisab_on(date)
      @nisab_by_date ||= {}
      @nisab_by_date.fetch(date) { @nisab_by_date[date] = nisab.at(date, currency) }
    end

    # Net zakatable wealth on each day of the window the hawl needs, built from
    # stored daily balances. Each account keeps today's treatment and exchange
    # rate, and today's debt deductions apply to every day (see the assumptions
    # in docs/zakat.md).
    def wealth_by_date(asset_lines, deductions, hawl_days)
      window_start = as_of - hawl_days - 31
      factors = asset_lines.filter_map do |line|
        next if line.excluded_reason || line.treatment.nil?

        factor = convert(line.treatment.ratio, line.account)
        [ line.account.id, factor ] if factor
      end.to_h
      return {} if factors.empty?

      latest = latest_balances_on(window_start - 1, factors.keys)
      daily = Balance.joins(:account)
        .where(account_id: factors.keys, date: window_start..as_of)
        .where("balances.currency = accounts.currency")
        .order(:date)
        .pluck(:account_id, :date, :end_balance)
        .group_by(&:second)

      (window_start..as_of).each_with_object({}) do |date, series|
        daily.fetch(date, []).each { |account_id, _, balance| latest[account_id] = balance }
        next if latest.empty?

        total = latest.sum { |account_id, balance| balance * factors[account_id] }
        series[date] = total - deductions
      end
    end

    def balances
      @balances ||= latest_balances_on(as_of, accounts.map(&:id))
    end

    # The latest stored balance on or before a date for each account, read in one query.
    def latest_balances_on(date, account_ids)
      Balance.joins(:account)
        .where(account_id: account_ids, date: ..date)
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

    def nisab
      @nisab ||= Zakat::Nisab.new(setting, user.family)
    end

    def classifier
      @classifier ||= Zakat::Classifier.new(setting)
    end

    def debt_deduction
      @debt_deduction ||= Zakat::DebtDeduction.new(setting)
    end
end
