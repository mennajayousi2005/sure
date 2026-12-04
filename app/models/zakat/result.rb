# One user's Zakat on a date, with every line that produced it.
Zakat::Result = Data.define(
  :as_of, :currency, :asset_lines, :debt_lines,
  :zakatable_assets, :deductions, :net_wealth, :nisab, :rate, :amount_due
) do
  def status
    return :missing_metal_price if nisab.nil?
    return :below_nisab if net_wealth < nisab.amount

    :due
  end

  # Accounts the user should look at, grouped by why they were left out.
  def warnings
    (asset_lines + debt_lines)
      .select { |line| line.excluded_reason.in?(%i[needs_review missing_balance missing_exchange_rate needs_input]) }
      .group_by(&:excluded_reason)
      .transform_values { |lines| lines.map(&:account) }
  end
end
