# How much of an account's value counts as zakatable wealth, and why.
#   ratio           - share of the balance that is zakatable, from 0 to 1
#   rule_key        - key under zakat.rules in the locale files, naming the rule
#   source_keys     - keys under zakat.sources for the evidence behind the rule
#   needs_review    - true when the app cannot tell without the user's input
#   default_applied - true when no one classified the account and the
#                     default for its type was used
#   securities_only - the ratio applies to the invested part only; the cash
#                     held in the account always counts in full (D7)
Zakat::Treatment = Data.define(:ratio, :rule_key, :source_keys, :needs_review, :default_applied, :securities_only) do
  def initialize(ratio:, rule_key:, source_keys: [], needs_review: false, default_applied: false, securities_only: false)
    super
  end

  def zakatable?
    ratio.positive? && !needs_review
  end
end
