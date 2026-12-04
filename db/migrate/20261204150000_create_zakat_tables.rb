class CreateZakatTables < ActiveRecord::Migration[8.1]
  def change
    create_table :zakat_settings, id: :uuid do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }, type: :uuid, index: { unique: true }
      t.string :nisab_standard, null: false, default: "gold"
      t.string :hawl_method, null: false, default: "hanafi"
      t.string :year_type, null: false, default: "lunar"
      t.string :debt_method, null: false, default: "due_within_year"
      t.boolean :jewelry_zakatable, null: false, default: true
      t.date :hawl_start_date
      t.uuid :excluded_account_ids, array: true, null: false, default: []

      t.timestamps
    end

    add_check_constraint :zakat_settings, "nisab_standard IN ('gold','silver')", name: "chk_zakat_settings_nisab_standard"
    add_check_constraint :zakat_settings, "hawl_method IN ('hanafi','majority')", name: "chk_zakat_settings_hawl_method"
    add_check_constraint :zakat_settings, "year_type IN ('lunar','solar')", name: "chk_zakat_settings_year_type"
    add_check_constraint :zakat_settings,
                         "debt_method IN ('due_within_year','no_deduction','full_balance')",
                         name: "chk_zakat_settings_debt_method"

    create_table :zakat_account_settings, id: :uuid do |t|
      t.references :account, null: false, foreign_key: { on_delete: :cascade }, type: :uuid, index: { unique: true }
      t.string :usage
      t.decimal :zakatable_percent, precision: 5, scale: 2
      t.decimal :annual_due_amount, precision: 19, scale: 4

      t.timestamps
    end

    add_check_constraint :zakat_account_settings,
                         "zakatable_percent IS NULL OR (zakatable_percent >= 0 AND zakatable_percent <= 100)",
                         name: "chk_zakat_account_settings_percent_range"
    add_check_constraint :zakat_account_settings,
                         "annual_due_amount IS NULL OR annual_due_amount >= 0",
                         name: "chk_zakat_account_settings_annual_due_non_negative"

    create_table :zakat_metal_prices, id: :uuid do |t|
      t.references :family, null: false, foreign_key: { on_delete: :cascade }, type: :uuid
      t.string :metal, null: false
      t.date :date, null: false
      t.decimal :price_per_gram, precision: 19, scale: 4, null: false
      t.string :currency, null: false

      t.timestamps
    end

    add_index :zakat_metal_prices, [ :family_id, :metal, :date, :currency ],
              unique: true,
              name: "index_zakat_metal_prices_unique_per_day"
    add_check_constraint :zakat_metal_prices, "metal IN ('gold','silver')", name: "chk_zakat_metal_prices_metal"
    add_check_constraint :zakat_metal_prices, "price_per_gram > 0", name: "chk_zakat_metal_prices_price_positive"
  end
end
