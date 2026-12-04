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

  test "unclassified account type flags needs_review instead of guessing" do
    result = classifier_for.treatment_for(accounts(:crypto))
    assert_not result.zakatable?
    assert result.needs_review
    assert_equal :pending_classification, result.rule_key
  end
end
