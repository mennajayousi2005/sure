require "test_helper"

class Zakat::AccountSettingsControllerTest < ActionDispatch::IntegrationTest
  test "owner can reclassify their own account" do
    sign_in @user = users(:family_admin)
    account = accounts(:depository)

    patch zakat_account_setting_path(account), params: { zakat_account_setting: { usage: "personal" } }

    assert_redirected_to edit_zakat_settings_path(anchor: "accounts")
    assert_equal "personal", account.reload.zakat_account_setting.usage
  end

  test "read_only shared account cannot be reclassified by the member it's shared with" do
    sign_in @user = users(:family_member)
    account = accounts(:credit_card) # shared read_only with family_member

    patch zakat_account_setting_path(account), params: { zakat_account_setting: { usage: "trade_goods" } }

    assert_response :not_found
    assert_nil account.reload.zakat_account_setting
  end

  test "account from another family is completely invisible" do
    sign_in @user = users(:family_admin)
    other_account = families(:empty).accounts.create!(name: "Elsewhere", balance: 2000, currency: "USD", accountable: Depository.new)

    patch zakat_account_setting_path(other_account), params: { zakat_account_setting: { usage: "personal" } }

    assert_response :not_found
  end
end
