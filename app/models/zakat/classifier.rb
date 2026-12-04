class Zakat::Classifier
  def initialize(setting)
    @setting = setting
  end

  def treatment_for(account)
    return treatment(0, :liability) if account.liability?

    account_setting = account.zakat_account_setting
    return manual_override_treatment(account_setting) if account_setting&.zakatable_percent.present?

    treatment_for_usage(account_setting&.usage, account)
  end

  private
    attr_reader :setting

    def treatment_for_usage(usage, account)
      case usage
      when "trading"
        treatment(1, :investment_held_for_trading, source_keys: [ :iifa_resolution_121 ])
      when "long_term"
        treatment(1, :investment_held_long_term, source_keys: [ :iifa_resolution_28 ])
      when "retirement_excluded"
        treatment(0, :retirement_account_not_accessible, source_keys: [ :amja_retirement_zakat ])
      when "retirement_included"
        treatment(1, :retirement_account_accessible, source_keys: [ :amja_retirement_zakat ])
      when "personal"
        treatment(0, :personal_use_property_or_vehicle, source_keys: [ :ijma_personal_use_assets ])
      when "rental"
        treatment(0, :rental_property_itself_not_zakatable, source_keys: [ :aaoifi_ss35_rental ])
      when "trade"
        treatment(1, :trade_goods_property_or_vehicle, source_keys: [ :ijma_trade_goods ])
      when "gold_savings", "silver_savings"
        treatment(1, :monetary_metal_savings, source_keys: [ :ijma_gold_silver_zakatable ])
      when "gold_jewelry", "silver_jewelry"
        treatment(setting.jewelry_zakatable? ? 1 : 0, :jewelry_per_family_setting, source_keys: [ :zakat_settings_jewelry_zakatable ])
      when "trade_goods"
        treatment(1, :trade_goods, source_keys: [ :ijma_trade_goods ])
      when "personal_item"
        treatment(0, :personal_item_not_zakatable, source_keys: [ :ijma_personal_use_assets ])
      else
        default_treatment_for(account)
      end
    end

    def default_treatment_for(account)
      if account.accountable_type == "Depository"
        treatment(1, :cash_and_bank_deposits)
      else
        treatment(1, :pending_classification, needs_review: true)
      end
    end

    def manual_override_treatment(account_setting)
      treatment(account_setting.zakatable_percent / 100, :manual_override)
    end

    def treatment(ratio, rule_key, source_keys: [], needs_review: false)
      Zakat::Treatment.new(ratio: ratio.to_d, rule_key: rule_key, source_keys: source_keys, needs_review: needs_review)
    end
end
