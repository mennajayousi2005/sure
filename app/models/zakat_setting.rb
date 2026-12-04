# One user's Zakat choices. Zakat is an individual duty, so settings belong to
# a user rather than to the family.
class ZakatSetting < ApplicationRecord
  belongs_to :user

  enum :nisab_standard, { gold: "gold", silver: "silver" }, prefix: :nisab, validate: true
  enum :hawl_method, { hanafi: "hanafi", majority: "majority" }, prefix: :hawl, validate: true
  enum :year_type, { lunar: "lunar", solar: "solar" }, prefix: :year, validate: true
  enum :debt_method,
       { due_within_year: "due_within_year", no_deduction: "no_deduction", full_balance: "full_balance" },
       prefix: :debt, validate: true

  validates :user_id, uniqueness: true
  validates :hawl_start_date, comparison: { less_than_or_equal_to: -> { Date.current } }, allow_nil: true

  # The saved settings, or unsaved defaults for a user who never changed them.
  def self.for(user)
    find_by(user: user) || new(user: user)
  end

  def excluded?(account)
    excluded_account_ids.include?(account.id)
  end
end
