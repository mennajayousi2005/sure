require "test_helper"

class Zakat::SettingsControllerTest < ActionDispatch::IntegrationTest
  test "user can edit their own zakat settings" do
    sign_in @user = users(:family_admin)
    get edit_zakat_settings_path
    assert_response :success
  end

  test "the accounts section names account types in Arabic" do
    sign_in users(:family_admin)
    get edit_zakat_settings_path(zakat_locale: "ar")

    assert_select "#accounts", text: /نقد،/
    assert_select "#accounts", text: /Cash/, count: 0
  end

  test "excluded_account_ids is filtered to accounts the user can actually see" do
    sign_in @user = users(:family_admin)
    other_account = families(:empty).accounts.create!(name: "Elsewhere", balance: 2000, currency: "USD", accountable: Depository.new)

    patch zakat_settings_path, params: { zakat_setting: { excluded_account_ids: [ other_account.id ] } }

    assert_not_includes ZakatSetting.for(users(:family_admin)).excluded_account_ids, other_account.id
  end
end
