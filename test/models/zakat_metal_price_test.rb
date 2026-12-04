require "test_helper"

class ZakatMetalPriceTest < ActiveSupport::TestCase
  setup do
    @family = families(:dylan_family)
  end

  def build_price(**attributes)
    ZakatMetalPrice.new({ family: @family, metal: "gold", date: Date.current, price_per_gram: 300, currency: "ILS" }.merge(attributes))
  end

  test "a gold price with a positive amount on a past date is valid" do
    assert build_price(date: 1.month.ago.to_date).valid?
  end

  test "rejects a price of zero or less" do
    assert_not build_price(price_per_gram: 0).valid?
    assert_not build_price(price_per_gram: -10).valid?
  end

  test "rejects a date in the future" do
    assert_not build_price(date: Date.current + 1.day).valid?
  end

  test "accepts only gold or silver" do
    assert build_price(metal: "silver").valid?
    assert_not build_price(metal: "copper").valid?
  end

  test "allows one price per metal, day and currency" do
    build_price.save!

    assert_not build_price.valid?
    assert build_price(currency: "USD").valid?
  end
end
