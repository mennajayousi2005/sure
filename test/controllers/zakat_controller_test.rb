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
end
