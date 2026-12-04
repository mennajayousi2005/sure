# A record that the user paid the Zakat that fell due on one hawl anniversary.
# It does not move money or create a transaction; it only tells the Zakat page
# that this year is settled, so the next anniversary becomes the one to watch.
class ZakatPayment < ApplicationRecord
  belongs_to :user

  validates :due_on, :paid_on, :currency, presence: true
  validates :due_on, uniqueness: { scope: :user_id }
  validates :amount, numericality: { greater_than_or_equal_to: 0 }
end
