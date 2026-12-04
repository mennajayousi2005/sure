# Decides how each account counts for Zakat (decisions 6 to 9 in docs/zakat.md).
class Zakat::Classifier
  def initialize(setting)
    @setting = setting
  end

  def treatment_for(account)
    return treatment(0, :liability) if account.liability?

    # Placeholder until the per-type rules land: every asset counts in full.
    treatment(1, :pending_classification)
  end

  private
    attr_reader :setting

    def treatment(ratio, rule_key, source_keys: [], needs_review: false)
      Zakat::Treatment.new(ratio: ratio.to_d, rule_key: rule_key, source_keys: source_keys, needs_review: needs_review)
    end
end
