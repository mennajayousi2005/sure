require "test_helper"

class ZakatControllerTest < ActionDispatch::IntegrationTest
  test "shows the current user's own zakat result" do
    sign_in @user = users(:family_admin)
    get zakat_path
    assert_response :success
  end

  test "shows the monthly breakdown for the current user" do
    sign_in @user = users(:family_admin)
    get zakat_monthly_breakdown_path
    assert_response :success
  end

  test "the Zakat pages switch to Arabic, right to left, and stay so until switched back" do
    sign_in users(:family_admin)

    get zakat_path(zakat_locale: "ar")
    assert_response :success
    assert_select "div[dir=rtl][lang=ar] h1", text: "الزكاة"
    assert_includes response.body, "الرئيسية"

    get edit_zakat_settings_path
    assert_select "div[dir=rtl] h1", text: "إعدادات الزكاة"

    get zakat_path(zakat_locale: "en")
    assert_select "div[dir=ltr] h1", text: "Zakat"
  end

  test "choosing Arabic on the Zakat pages leaves the rest of the app as it was" do
    sign_in users(:family_admin)
    get zakat_path(zakat_locale: "ar")

    get transactions_path
    assert_response :success
    assert_equal :en, I18n.locale
    assert_select "div[dir=rtl]", count: 0
  end

  test "an unknown language choice is ignored" do
    sign_in users(:family_admin)
    get zakat_path(zakat_locale: "xx")
    assert_select "div[dir=ltr] h1", text: "Zakat"
  end

  test "amounts use the household's own main currency, whatever it is" do
    user = users(:family_admin)
    user.family.update!(currency: "EUR")
    sign_in user

    get zakat_path
    assert_select "[data-testid=zakat-currency]", text: /EUR/
  end

  test "the language toggle is never prefetched, so hovering it does not switch the language" do
    sign_in users(:family_admin)
    get zakat_path(zakat_locale: "ar")

    assert_select "a[href*='zakat_locale=en'][data-turbo-prefetch=false]"
  end
end
