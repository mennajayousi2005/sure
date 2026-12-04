require "test_helper"

class ZakatMetalPriceTest < ActiveSupport::TestCase
  setup do
    @family = Family.create!(name: "Test Family")
  end

  test "valid price record" do
    price = ZakatMetalPrice.new(
      family: @family,
      metal: "gold",
      date: Date.current,
      price_per_gram: 75.50,
      currency: "USD"
    )
    assert price.valid?
  end

  test "rejects invalid metal" do
    price = ZakatMetalPrice.new(
      family: @family,
      metal: "platinum",
      date: Date.current,
      price_per_gram: 75.50,
      currency: "USD"
    )
    assert_not price.valid?
  end

  test "rejects non-positive price" do
    price = ZakatMetalPrice.new(
      family: @family,
      metal: "gold",
      date: Date.current,
      price_per_gram: 0,
      currency: "USD"
    )
    assert_not price.valid?
  end

  test "latest_for returns most recent price on or before given date" do
    ZakatMetalPrice.create!(family: @family, metal: "gold", date: 10.days.ago.to_date, price_per_gram: 70, currency: "USD")
    newer = ZakatMetalPrice.create!(family: @family, metal: "gold", date: 2.days.ago.to_date, price_per_gram: 75, currency: "USD")

    result = ZakatMetalPrice.latest_for(family: @family, metal: "gold", currency: "USD")
    assert_equal newer, result
  end

  test "latest_for returns nil when no price exists" do
    result = ZakatMetalPrice.latest_for(family: @family, metal: "silver", currency: "USD")
    assert_nil result
  end

  test "age_in_days computes correctly" do
    price = ZakatMetalPrice.create!(family: @family, metal: "gold", date: 5.days.ago.to_date, price_per_gram: 70, currency: "USD")
    assert_equal 5, price.age_in_days
  end
end