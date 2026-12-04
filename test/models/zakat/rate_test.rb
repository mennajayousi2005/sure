require "test_helper"

class Zakat::RateTest < ActiveSupport::TestCase
  setup do
    @user = users(:family_admin)
  end

  test "lunar year returns 2.5 percent and 354 days" do
    setting = ZakatSetting.create!(user: @user, year_type: "lunar")
    rate = Zakat::Rate.new(setting)

    assert_equal BigDecimal("0.025"), rate.percent
    assert_equal 354, rate.hawl_days
  end

  test "solar year returns AAOIFI-adjusted rate and 365 days" do
    setting = ZakatSetting.create!(user: @user, year_type: "solar")
    rate = Zakat::Rate.new(setting)

    assert_equal 365, rate.hawl_days
    assert_in_delta 0.02577, rate.percent.to_f, 0.0001
  end
end
