require "test_helper"

class Zakat::MetalPriceImporterTest < ActiveSupport::TestCase
  include ProviderTestHelper

  setup do
    @family = families(:dylan_family)
    @family.update!(currency: "EUR")
    @provider = mock
    @day = Date.current - 1
    price = ->(value) { [ Provider::SecurityConcept::Price.new(symbol: "X", date: @day, price: value, currency: "USD", exchange_operating_mic: nil) ] }
    @provider.stubs(:fetch_security_prices).with(has_entry(:symbol, "GC=F")).returns(provider_success_response(price.call(3110.34768)))
    @provider.stubs(:fetch_security_prices).with(has_entry(:symbol, "SI=F")).returns(provider_success_response(price.call(31.1034768)))
    @provider.stubs(:fetch_exchange_rates).returns(
      provider_success_response([ Provider::ExchangeRateConcept::Rate.new(date: @day - 2, from: "USD", to: "EUR", rate: 0.9) ])
    )
  end

  def import
    Zakat::MetalPriceImporter.new(@family, start_date: @day - 5, end_date: @day, provider: @provider).import
  end

  test "converts troy ounces in USD to grams in the family currency" do
    assert_equal 2, import.imported

    gold = @family.zakat_metal_prices.find_by!(metal: "gold", date: @day)
    assert_equal "EUR", gold.currency
    assert_equal "market", gold.source
    assert_in_delta 90.0, gold.price_per_gram, 0.0001 # 3110.35 / 31.10 oz->g = 100 USD * 0.9
    assert_in_delta 0.9, @family.zakat_metal_prices.find_by!(metal: "silver").price_per_gram, 0.0001
  end

  test "never overwrites a price the user entered" do
    @family.zakat_metal_prices.create!(metal: "gold", date: @day, currency: "EUR", price_per_gram: 77, source: "manual")

    assert_equal 1, import.imported
    assert_equal 77, @family.zakat_metal_prices.find_by!(metal: "gold", date: @day).price_per_gram
  end

  test "a provider failure imports nothing and reports why" do
    @provider.stubs(:fetch_security_prices).returns(provider_error_response(StandardError.new("down")))

    result = import
    assert_not result.success?
    assert result.errors.any? { |e| e.include?("down") }
  end
end
