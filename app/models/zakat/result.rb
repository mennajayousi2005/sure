# One user's Zakat on a date, with every line that produced it.
Zakat::Result = Data.define(
  :as_of, :currency, :asset_lines, :debt_lines,
  :zakatable_assets, :deductions, :net_wealth, :nisab, :rate, :hawl
) do
  def status
    return :missing_metal_price if nisab.nil?
    return :below_nisab if net_wealth < nisab.amount
    return :due if hawl.complete?

    hawl.state
  end

  # What is owed now: only once the hawl is complete and wealth is at or above nisab.
  def amount_due
    return 0.to_d if status == :below_nisab

    projected_amount if status == :due
  end

  # What would be owed if the hawl were complete today. An estimate while the
  # year is still running.
  def projected_amount
    return if nisab.nil?
    return 0.to_d if net_wealth < nisab.amount

    (net_wealth * rate.percent).round(2)
  end

  # Accounts the user should look at, grouped by why they were left out.
  def warnings
    (asset_lines + debt_lines)
      .select { |line| line.excluded_reason.in?(%i[needs_review missing_balance missing_exchange_rate needs_input]) }
      .group_by(&:excluded_reason)
      .transform_values { |lines| lines.map(&:account) }
  end
end
