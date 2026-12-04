require "test_helper"

class Zakat::ClassifierTest < ActiveSupport::TestCase
  setup do
    @user = users(:family_admin)
  end

  def classifier_for(jewelry_zakatable: true)
    setting = ZakatSetting.create!(user: @user, jewelry_zakatable: jewelry_zakatable)
    Zakat::Classifier.new(setting)
  end

  test "liability accounts are never zakatable" do
    result = classifier_for.treatment_for(accounts(:loan))
    assert_equal 0.to_d, result.ratio
    assert_equal :liability, result.rule_key
  end

  test "manual zakatable_percent override wins over usage" do
    account = accounts(:property)
    ZakatAccountSetting.create!(account: account, usage: "personal", zakatable_percent: 40)

    result = classifier_for.treatment_for(account)
    assert_equal 0.4.to_d, result.ratio
    assert_equal :manual_override, result.rule_key
  end

  test "investment held for trading is fully zakatable" do
    account = accounts(:investment)
    ZakatAccountSetting.create!(account: account, usage: "trading")

    result = classifier_for.treatment_for(account)
    assert result.zakatable?
    assert_equal 1.to_d, result.ratio
  end

  test "retirement account excluded from zakat" do
    account = accounts(:investment)
    ZakatAccountSetting.create!(account: account, usage: "retirement_excluded")

    result = classifier_for.treatment_for(account)
    assert_not result.zakatable?
    assert_equal 0.to_d, result.ratio
  end

  test "personal use property is not zakatable" do
    account = accounts(:property)
    ZakatAccountSetting.create!(account: account, usage: "personal")

    result = classifier_for.treatment_for(account)
    assert_not result.zakatable?
  end

  test "property held for trade is fully zakatable" do
    account = accounts(:property)
    ZakatAccountSetting.create!(account: account, usage: "trade")

    result = classifier_for.treatment_for(account)
    assert result.zakatable?
    assert_equal 1.to_d, result.ratio
  end

  test "gold jewelry follows the family's jewelry_zakatable setting" do
    account = accounts(:other_asset)
    ZakatAccountSetting.create!(account: account, usage: "gold_jewelry")
    setting = ZakatSetting.create!(user: @user, jewelry_zakatable: true)
    classifier = Zakat::Classifier.new(setting)

    assert classifier.treatment_for(account).zakatable?

    setting.update!(jewelry_zakatable: false)
    assert_not classifier.treatment_for(account).zakatable?
  end

  test "depository cash is always zakatable even without a usage set" do
    result = classifier_for.treatment_for(accounts(:depository))
    assert result.zakatable?
    assert_equal 1.to_d, result.ratio
  end

  test "an account type with no safe default flags needs_review instead of guessing" do
    result = classifier_for.treatment_for(accounts(:other_asset))
    assert_not result.zakatable?
    assert result.needs_review
    assert_equal :pending_classification, result.rule_key
  end

  test "crypto defaults to market value and says it is a default" do
    result = classifier_for.treatment_for(accounts(:crypto))
    assert result.zakatable?
    assert result.default_applied
    assert_equal :crypto_as_currency_or_trade, result.rule_key
  end

  test "unclassified property and vehicles default to personal use" do
    result = classifier_for.treatment_for(accounts(:property))
    assert_equal 0.to_d, result.ratio
    assert result.default_applied
    assert_equal :personal_use_property_or_vehicle, result.rule_key
  end

  test "unclassified brokerage defaults to held for trading" do
    result = classifier_for.treatment_for(accounts(:investment))
    assert_equal 1.to_d, result.ratio
    assert result.default_applied
  end

  test "tax-deferred retirement accounts default to excluded" do
    account = accounts(:investment)
    account.accountable.update_columns(subtype: "401k")
    result = classifier_for.treatment_for(account.reload)
    assert_equal 0.to_d, result.ratio
    assert_equal :retirement_account_not_accessible, result.rule_key
    assert result.default_applied
  end

  test "long-term shares without a percentage need review" do
    account = accounts(:investment)
    ZakatAccountSetting.create!(account: account, usage: "long_term")
    result = classifier_for.treatment_for(account)
    assert result.needs_review
    assert_equal :investment_long_term_needs_percent, result.rule_key
  end

  test "long-term shares apply the percentage to securities only" do
    account = accounts(:investment)
    ZakatAccountSetting.create!(account: account, usage: "long_term", zakatable_percent: 30)
    result = classifier_for.treatment_for(account)
    assert_equal 0.3.to_d, result.ratio
    assert result.securities_only
  end

  test "trading and long-term cite the right Fiqh Academy resolutions" do
    trading = Zakat::Classifier.new(ZakatSetting.new).send(:treatment_for_usage, "trading", nil)
    long_term = Zakat::Classifier.new(ZakatSetting.new).send(:treatment_for_usage, "long_term", 30.to_d)
    assert_includes trading.source_keys, :iifa_28
    assert_includes long_term.source_keys, :iifa_121
  end
end
