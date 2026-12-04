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

  test "before the first price, the earliest price stands in as an estimate" do
    setting = ZakatSetting.create!(user: @user, nisab_standard: "gold")
    ZakatMetalPrice.create!(family: @family, metal: "gold", date: Date.current, price_per_gram: 90, currency: "USD")

    nisab = Zakat::Nisab.new(setting, @family).at(400.days.ago.to_date, "USD")
    assert_equal 85 * 90, nisab.amount
    assert nisab.estimated
    assert nisab.stale?(400.days.ago.to_date)
  end

  test "a price older than 45 days is flagged as stale" do
    setting = ZakatSetting.create!(user: @user, nisab_standard: "gold")
    ZakatMetalPrice.create!(family: @family, metal: "gold", date: 60.days.ago.to_date, price_per_gram: 90, currency: "USD")

    nisab = Zakat::Nisab.new(setting, @family).at(Date.current, "USD")
    assert_not nisab.estimated
    assert nisab.stale?(Date.current)
  end
end
