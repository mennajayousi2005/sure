class CreateZakatPayments < ActiveRecord::Migration[8.1]
  def change
    create_table :zakat_payments, id: :uuid do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }, type: :uuid
      t.date :due_on, null: false
      t.date :paid_on, null: false
      t.decimal :amount, precision: 19, scale: 4, null: false
      t.string :currency, null: false
      t.string :note

      t.timestamps
    end

    add_index :zakat_payments, [ :user_id, :due_on ], unique: true
    add_check_constraint :zakat_payments, "amount >= 0", name: "chk_zakat_payments_amount_non_negative"
  end
end
