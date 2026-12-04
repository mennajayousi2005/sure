class AddSourceToZakatMetalPrices < ActiveRecord::Migration[8.1]
  def change
    add_column :zakat_metal_prices, :source, :string, null: false, default: "manual"
    add_check_constraint :zakat_metal_prices, "source IN ('manual','market')", name: "chk_zakat_metal_prices_source"
  end
end
