# Decides how much of an asset account's balance counts as zakatable wealth
# (decisions 6 to 9 in docs/zakat.md).
#
# The user's own classification of the account always wins. Without one, a
# default is picked from the account type and marked as such, so the page can
# say "counted by default, change it in settings" next to the line.
class Zakat::Classifier
  # Subtypes whose money is normally locked until retirement. Tax treatment
  # alone does not prove that (D8), so these are only a default to review.
  RETIREMENT_SUBTYPES = %w[
    401k roth_401k 403b 457b tsp ira roth_ira sep_ira simple_ira
    sipp workplace_pension_uk rrsp dpsp lira rrif
    pension retirement super superannuation
  ].freeze

  def initialize(setting)
    @setting = setting
  end

  def treatment_for(account)
    return treatment(0, :liability) if account.liability?

    account_setting = account.zakat_account_setting
    usage = account_setting&.usage
    percent = account_setting&.zakatable_percent

    # A share the user entered wins, except for long-term shares, where it
    # applies to the invested part only (see treatment_for_usage).
    return treatment(percent / 100, :manual_override) if percent.present? && usage != "long_term"

    if usage.present?
      treatment_for_usage(usage, percent)
    else
      default_treatment_for(account)
    end
  end

  private
    attr_reader :setting

    def treatment_for_usage(usage, percent)
      case usage
      when "trading"
        treatment(1, :investment_held_for_trading, source_keys: %i[iifa_28 jordan_3279])
      when "long_term"
        # Only the share of the companies' zakatable assets counts (IIFA 28 and
        # 121). The user enters that share; without it the line cannot be valued.
        if percent.present?
          treatment(percent / 100, :investment_held_long_term, source_keys: %i[iifa_28 iifa_121 jordan_3279], securities_only: true)
        else
          treatment(0, :investment_long_term_needs_percent, source_keys: %i[iifa_28 iifa_121], needs_review: true)
        end
      when "retirement_excluded"
        treatment(0, :retirement_account_not_accessible, source_keys: %i[amja_401k zfa_retirement])
      when "retirement_included"
        treatment(1, :retirement_account_accessible, source_keys: %i[amja_401k zfa_retirement])
      when "crypto"
        treatment(1, :crypto_as_currency_or_trade, source_keys: %i[perlis_bitcoin nzf_bitcoin])
      when "personal"
        treatment(0, :personal_use_property_or_vehicle, source_keys: %i[bukhari_1464])
      when "rental"
        treatment(0, :rental_property_itself_not_zakatable, source_keys: %i[iifa_2])
      when "trade"
        treatment(1, :trade_goods_property_or_vehicle, source_keys: %i[dorar_trade_goods])
      when "gold_savings", "silver_savings"
        treatment(1, :monetary_metal_savings, source_keys: %i[abudawud_1573])
      when "gold_jewelry", "silver_jewelry"
        if setting.jewelry_zakatable?
          treatment(1, :jewelry_zakatable_hanafi, source_keys: %i[abudawud_1563 dorar_jewelry])
        else
          treatment(0, :jewelry_exempt_majority, source_keys: %i[muwatta_jewelry dorar_jewelry])
        end
      when "trade_goods"
        treatment(1, :trade_goods, source_keys: %i[dorar_trade_goods])
      when "personal_item"
        treatment(0, :personal_item_not_zakatable, source_keys: %i[bukhari_1464])
      else
        default_treatment_for(nil)
      end
    end

    # Defaults by account type, as listed in the decision matrix of docs/zakat.md.
    def default_treatment_for(account)
      case account&.accountable_type
      when "Depository"
        treatment(1, :cash_and_bank_deposits, source_keys: %i[abudawud_1573 iifa_21 qaradawi_paper_money])
      when "Investment"
        if retirement_account?(account)
          treatment(0, :retirement_account_not_accessible, source_keys: %i[amja_401k zfa_retirement], default_applied: true)
        else
          treatment(1, :investment_held_for_trading, source_keys: %i[iifa_28 jordan_3279], default_applied: true)
        end
      when "Crypto"
        treatment(1, :crypto_as_currency_or_trade, source_keys: %i[perlis_bitcoin nzf_bitcoin], default_applied: true)
      when "Property", "Vehicle"
        treatment(0, :personal_use_property_or_vehicle, source_keys: %i[bukhari_1464], default_applied: true)
      else
        treatment(0, :pending_classification, needs_review: true)
      end
    end

    def retirement_account?(account)
      investment = account.accountable
      RETIREMENT_SUBTYPES.include?(account.subtype.to_s) ||
        (investment.respond_to?(:tax_treatment) && investment.tax_treatment.to_s == "tax_deferred")
    end

    def treatment(ratio, rule_key, source_keys: [], needs_review: false, default_applied: false, securities_only: false)
      Zakat::Treatment.new(
        ratio: ratio.to_d, rule_key: rule_key, source_keys: source_keys,
        needs_review: needs_review, default_applied: default_applied, securities_only: securities_only
      )
    end
end
