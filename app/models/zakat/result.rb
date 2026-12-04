# One user's Zakat on a date, with every line that produced it.
#   hawl         - nil for single-day snapshots (monthly breakdown)
#   due_snapshot - the result on the hawl anniversary, when one has passed;
#                  Zakat is owed on the wealth held that day
#   payment      - the ZakatPayment recorded for that anniversary, if any
Zakat::Result = Data.define(
  :as_of, :currency, :asset_lines, :debt_lines,
  :zakatable_assets, :deductions, :net_wealth, :nisab, :rate, :hawl,
  :setting, :due_snapshot, :payment
) do
  def initialize(setting: nil, due_snapshot: nil, payment: nil, hawl: nil, **attributes)
    super
  end

  def status
    return :missing_metal_price if nisab.nil?
    if hawl&.complete?
      return :below_nisab if due_snapshot && due_snapshot.net_wealth < (due_snapshot.nisab || nisab).amount

      return payment ? :paid : :due
    end
    return :below_nisab if net_wealth < nisab.amount
    return :snapshot if hawl.nil?
    return :below_nisab if hawl.state == :below_nisab

    hawl.state
  end

  def due_on
    hawl&.due_on if hawl&.complete?
  end

  # The wealth Zakat is owed on: the anniversary's when one has passed.
  def wealth_due
    (due_snapshot || self).net_wealth if status.in?(%i[due paid])
  end

  # What is owed now: only once the hawl is complete and wealth was at or
  # above nisab on the anniversary. Zero below nisab; nil while not yet known.
  def amount_due
    return 0.to_d if status == :below_nisab
    return unless status == :due

    (wealth_due * rate.percent).round(2)
  end

  # What would be owed on today's wealth if the year ended today. An estimate
  # while the year is still running, and the outlook for the next anniversary.
  def projected_amount
    return if nisab.nil?
    return 0.to_d if net_wealth < nisab.amount

    (net_wealth * rate.percent).round(2)
  end

  def estimated_nisab?
    nisab.present? && nisab.stale?(as_of)
  end

  def counted_lines
    asset_lines.reject(&:excluded_reason)
  end

  def zakatable_lines
    counted_lines.select { |line| line.zakatable_amount.to_d.positive? }
  end

  def defaulted_lines
    counted_lines.select { |line| line.treatment&.default_applied }
  end

  # Accounts the user should look at, grouped by why they were left out.
  def warnings
    (asset_lines + debt_lines)
      .select { |line| line.excluded_reason.in?(%i[needs_review missing_balance missing_exchange_rate needs_input]) }
      .group_by(&:excluded_reason)
      .transform_values { |lines| lines.map(&:account) }
  end
end
