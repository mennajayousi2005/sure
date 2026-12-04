# How one account counts for Zakat. It describes the account itself (a home
# lived in, gold worn as jewelry), so it is shared by everyone who can see the
# account; only users who can write to the account may change it.
class ZakatAccountSetting < ApplicationRecord
  USAGES = %w[
    trading long_term
    retirement_excluded retirement_included
    crypto
    personal rental trade
    gold_savings gold_jewelry silver_savings silver_jewelry trade_goods personal_item
  ].freeze

  belongs_to :account

  normalizes :usage, with: ->(usage) { usage.presence }

  validates :account_id, uniqueness: true
  validates :usage, inclusion: { in: USAGES }, allow_nil: true
  validates :zakatable_percent, numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 100 }, allow_nil: true
  validates :annual_due_amount, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
end
