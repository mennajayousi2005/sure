# Adds up one user's zakatable wealth on a date and applies the Zakat rules.
# Nothing is stored: the answer is read from account balances on every call,
# so adding, editing, deleting or importing past entries changes it as soon as
# the account's balances are rebuilt (docs/zakat.md, section 9).
class Zakat::Calculator
  AssetLine = Data.define(:account, :balance, :treatment, :zakatable_amount, :excluded_reason)
  DebtLine = Data.define(:account, :balance, :deduction, :deducted_amount, :excluded_reason)

  # How far back daily balances are read to find when the hawl began.
  MAX_HISTORY_YEARS = 10
  BALANCE_COLUMNS = { end_balance: :end_balance, end_cash_balance: :end_cash_balance }.freeze

  attr_reader :user, :as_of

  # with_hawl: false skips the daily history and the hawl; used for snapshots
  # (the monthly breakdown, the amount on a past anniversary) that only need
  # the wealth on one day.
  def initialize(user:, as_of: Date.current, with_hawl: true)
    @user = user
    @as_of = as_of
    @with_hawl = with_hawl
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
      rate = Zakat::Rate.new(setting)
      hawl = build_hawl(asset_lines, deductions, rate) if @with_hawl
      payment = user.zakat_payments.find_by(due_on: hawl.due_on) if hawl&.due_on

      Zakat::Result.new(
        as_of: as_of,
        currency: currency,
        asset_lines: asset_lines,
        debt_lines: debt_lines,
        zakatable_assets: zakatable_assets,
        deductions: deductions,
        net_wealth: net_wealth,
        nisab: nisab_on(as_of),
        rate: rate,
        hawl: hawl,
        setting: setting,
        due_snapshot: (snapshot_on(hawl.due_on) if hawl&.complete?),
        payment: payment
      )
    end

    def build_hawl(asset_lines, deductions, rate)
      gross, net = wealth_by_date(asset_lines, deductions)

      Zakat::Hawl.new(
        wealth_by_date: net,
        gross_by_date: gross,
        nisab_on: ->(date) { nisab_on(date)&.amount },
        method: setting.hawl_method,
        days: rate.hawl_days,
        as_of: as_of,
        start_date: setting.hawl_start_date
      ).result
    end

    # Zakat on an anniversary is owed on the wealth held that day, not today.
    def snapshot_on(date)
      return result_without_hawl if date == as_of

      self.class.new(user: user, as_of: date, with_hawl: false).result
    end

    def result_without_hawl
      self.class.new(user: user, as_of: as_of, with_hawl: false).result
    end

    # Zakat is an individual duty, so only accounts the user owns or chose to
    # count in their own finances are included (decision 11).
    def accounts
      @accounts ||= user.finance_accounts.visible.includes(:accountable, :zakat_account_setting).to_a
    end

    def asset_line(account)
      return asset_left_out(account, :excluded_by_user) if setting.excluded?(account)

      balance = balances[account.id]
      return asset_left_out(account, :missing_balance) if balance.nil?

      treatment = classifier.treatment_for(account)
      return asset_left_out(account, :needs_review, balance: balance, treatment: treatment) if treatment.needs_review

      amount = convert(zakatable_share(account, balance, treatment), account)
      return asset_left_out(account, :missing_exchange_rate, balance: balance, treatment: treatment) if amount.nil?

      AssetLine.new(account: account, balance: balance, treatment: treatment, zakatable_amount: amount, excluded_reason: nil)
    end

    # The long-term share applies to the securities only; cash waiting in the
    # account is money and counts in full (safeguard D7).
    def zakatable_share(account, balance, treatment)
      return balance * treatment.ratio unless treatment.securities_only

      cash = cash_balances.fetch(account.id, 0).to_d.clamp(0, [ balance, 0 ].max)
      cash + (balance - cash) * treatment.ratio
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

    # Zakatable assets (gross) and net zakatable wealth on each day since the
    # earliest stored balance, built from Sure's daily balances. Each account
    # keeps today's treatment and exchange rate, and today's debt deductions
    # apply to every day (see the assumptions in docs/zakat.md).
    def wealth_by_date(asset_lines, deductions)
      factors = asset_lines.filter_map do |line|
        next if line.excluded_reason || line.treatment.nil?

        factor = convert(line.treatment.ratio, line.account)
        [ line.account.id, factor ] if factor
      end.to_h
      return [ {}, {} ] if factors.empty?

      window_start = history_start(factors.keys)
      return [ {}, {} ] if window_start.nil?

      latest = {}
      daily = Balance.joins(:account)
        .where(account_id: factors.keys, date: window_start..as_of)
        .where("balances.currency = accounts.currency")
        .order(:date)
        .pluck(:account_id, :date, :end_balance)
        .group_by(&:second)

      gross = {}
      net = {}
      (window_start..as_of).each do |date|
        daily.fetch(date, []).each { |account_id, _, balance| latest[account_id] = balance }
        next if latest.empty?

        total = latest.sum { |account_id, balance| balance * factors[account_id] }
        gross[date] = total
        net[date] = total - deductions
      end
      [ gross, net ]
    end

    def history_start(account_ids)
      earliest = Balance.where(account_id: account_ids, date: ..as_of).minimum(:date)
      return if earliest.nil?

      [ [ earliest, setting.hawl_start_date ].compact.min, as_of - MAX_HISTORY_YEARS.years ].max
    end

    def balances
      @balances ||= latest_balances_on(as_of, accounts.map(&:id), :end_balance)
    end

    def cash_balances
      @cash_balances ||= latest_balances_on(as_of, accounts.map(&:id), :end_cash_balance)
    end

    # The latest stored balance on or before a date for each account, read in one query.
    def latest_balances_on(date, account_ids, column)
      amount = Balance.arel_table[BALANCE_COLUMNS.fetch(column)].as("amount")

      Balance.joins(:account)
        .where(account_id: account_ids, date: ..date)
        .where("balances.currency = accounts.currency")
        .select(Arel.sql("DISTINCT ON (balances.account_id) balances.account_id"), amount)
        .order("balances.account_id, balances.date DESC")
        .to_h { |balance| [ balance.account_id, balance.amount ] }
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
