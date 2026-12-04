# The price of one gram of gold or silver on a date, entered by the family.
# Nisab is measured in metal weight, so these prices turn it into money.
class ZakatMetalPrice < ApplicationRecord
  METALS = %w[gold silver].freeze

  belongs_to :family

  validates :metal, inclusion: { in: METALS }
  validates :date, :currency, presence: true
  validates :date, comparison: { less_than_or_equal_to: -> { Date.current } }, allow_nil: true
  validates :price_per_gram, numericality: { greater_than: 0 }
  validates :date, uniqueness: { scope: [ :family_id, :metal, :currency ] }
end
