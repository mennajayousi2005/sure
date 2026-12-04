require "test_helper"

class Zakat::MetalPricesControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in @user = users(:family_admin)
  end

  test "adds a price for the user's family" do
    assert_difference -> { @user.family.zakat_metal_prices.count }, 1 do
      post zakat_metal_prices_path, params: { zakat_metal_price: { metal: "gold", date: Date.current, price_per_gram: 300 } }
    end
    assert_equal "manual", @user.family.zakat_metal_prices.last.source
    assert_redirected_to edit_zakat_settings_path
  end

  test "cannot delete another family's price" do
    other = families(:empty).zakat_metal_prices.create!(metal: "gold", date: Date.current, currency: "USD", price_per_gram: 1)

    delete zakat_metal_price_path(other)

    assert_response :not_found
    assert ZakatMetalPrice.exists?(other.id)
  end

  test "import reports success" do
    Zakat::MetalPriceImporter.any_instance.stubs(:import).returns(Zakat::MetalPriceImporter::Result.new(imported: 5, errors: []))

    post import_zakat_metal_prices_path

    assert_redirected_to edit_zakat_settings_path(anchor: "metal-prices")
    assert_match "5", flash[:notice]
  end
end
