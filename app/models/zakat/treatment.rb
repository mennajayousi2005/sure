# How much of an account's value counts as zakatable wealth, and why.
#   ratio        - share of the balance that is zakatable, from 0 to 1
#   rule_key     - key under zakat.rules in the locale files, naming the rule
#   source_keys  - keys under zakat.sources for the evidence behind the rule
#   needs_review - true when the app cannot tell without the user's input
Zakat::Treatment = Data.define(:ratio, :rule_key, :source_keys, :needs_review) do
  def zakatable?
    ratio.positive? && !needs_review
  end
end
