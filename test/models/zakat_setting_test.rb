require "test_helper"

class ZakatSettingTest < ActiveSupport::TestCase
  setup do
    @user = users(:family_member)
  end

  test "defaults follow the documented choices for a user without saved settings" do
    setting = ZakatSetting.for(@user)

    assert setting.new_record?
    assert setting.nisab_gold?
    assert setting.hawl_hanafi?
    assert setting.year_lunar?
    assert setting.debt_due_within_year?
    assert setting.jewelry_zakatable
    assert_equal [], setting.excluded_account_ids
  end

  test "returns the saved settings when the user has them" do
    saved = ZakatSetting.create!(user: @user, nisab_standard: "silver")

    assert_equal saved, ZakatSetting.for(@user)
  end

  test "rejects an unknown nisab standard" do
    setting = ZakatSetting.new(user: @user, nisab_standard: "copper")

    assert_not setting.valid?
    assert setting.errors[:nisab_standard].any?
  end

  test "allows one settings row per user" do
    ZakatSetting.create!(user: @user)

    assert_not ZakatSetting.new(user: @user).valid?
  end

  test "rejects a hawl start date in the future" do
    setting = ZakatSetting.new(user: @user, hawl_start_date: Date.current + 1.day)

    assert_not setting.valid?
  end

  test "excluded? reads the excluded account ids" do
    setting = ZakatSetting.new(user: @user, excluded_account_ids: [ accounts(:depository).id ])

    assert setting.excluded?(accounts(:depository))
    assert_not setting.excluded?(accounts(:investment))
  end
end
