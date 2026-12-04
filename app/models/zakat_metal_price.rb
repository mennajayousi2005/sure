class ZakatMetalPrice < ApplicationRecord
  METALS = %w[gold silver].freeze
  SOURCES = %w[manual market].freeze

  belongs_to :family

  validates :metal, inclusion: { in: METALS }
  validates :source, inclusion: { in: SOURCES }
  validates :date, :currency, presence: true
  validates :date, comparison: { less_than_or_equal_to: -> { Date.current } }, allow_nil: true
  validates :price_per_gram, numericality: { greater_than: 0 }
  validates :date, uniqueness: { scope: [ :family_id, :metal, :currency ] }

  def self.latest_for(family:, metal:, currency:, as_of: Date.current)
    where(family: family, metal: metal, currency: currency)
      .where("date <= ?", as_of)
      .order(date: :desc)
      .first
  end

  def age_in_days(as_of: Date.current)
    (as_of - date).to_i
  end
end
