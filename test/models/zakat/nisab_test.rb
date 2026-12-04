require "test_helper"

class Zakat::NisabTest < ActiveSupport::TestCase
  setup do
    @family = families(:dylan_family)
    @user = users(:family_admin)
  end

  test "gold standard returns grams times latest gold price" do
    setting = ZakatSetting.create!(user: @user, nisab_standard: "gold")
    ZakatMetalPrice.create!(family: @family, metal: "gold", date: 3.days.ago.to_date, price_per_gram: 80, currency: "USD")

    nisab = Zakat::Nisab.new(setting, @family)
    assert_equal 85 * 80, nisab.at(Date.current, "USD").amount
  end

  test "silver standard returns grams times latest silver price" do
    setting = ZakatSetting.create!(user: @user, nisab_standard: "silver")
    ZakatMetalPrice.create!(family: @family, metal: "silver", date: 3.days.ago.to_date, price_per_gram: 1.2, currency: "USD")

    nisab = Zakat::Nisab.new(setting, @family)
    assert_equal 595 * 1.2, nisab.at(Date.current, "USD").amount
  end

  test "returns nil when no price recorded" do
    setting = ZakatSetting.create!(user: @user, nisab_standard: "gold")

    nisab = Zakat::Nisab.new(setting, @family)
    assert_nil nisab.at(Date.current, "USD")
  end

  test "uses price as of the given date, not a later price" do
    setting = ZakatSetting.create!(user: @user, nisab_standard: "gold")
    ZakatMetalPrice.create!(family: @family, metal: "gold", date: 10.days.ago.to_date, price_per_gram: 70, currency: "USD")
    ZakatMetalPrice.create!(family: @family, metal: "gold", date: Date.current, price_per_gram: 90, currency: "USD")

    nisab = Zakat::Nisab.new(setting, @family)
    assert_equal 85 * 70, nisab.at(8.days.ago.to_date, "USD").amount
  end
end