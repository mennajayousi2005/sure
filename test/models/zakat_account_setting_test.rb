require "test_helper"

class ZakatAccountSettingTest < ActiveSupport::TestCase
  setup do
    @account = accounts(:property)
  end

  test "accepts a known usage" do
    assert ZakatAccountSetting.new(account: @account, usage: "rental").valid?
  end

  test "rejects an unknown usage" do
    assert_not ZakatAccountSetting.new(account: @account, usage: "spaceship").valid?
  end

  test "keeps the zakatable percent between 0 and 100" do
    assert_not ZakatAccountSetting.new(account: @account, zakatable_percent: 101).valid?
    assert_not ZakatAccountSetting.new(account: @account, zakatable_percent: -1).valid?
    assert ZakatAccountSetting.new(account: @account, zakatable_percent: 30).valid?
  end

  test "rejects a negative annual due amount" do
    assert_not ZakatAccountSetting.new(account: @account, annual_due_amount: -5).valid?
  end

  test "allows one setting per account" do
    ZakatAccountSetting.create!(account: @account, usage: "personal")

    assert_not ZakatAccountSetting.new(account: @account, usage: "trade").valid?
  end
end
