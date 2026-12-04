require "test_helper"

class Zakat::PaymentsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in @user = users(:family_admin)
  end

  test "records a payment for the signed-in user" do
    post zakat_payments_path, params: { zakat_payment: { due_on: Date.current - 3, paid_on: Date.current, amount: 750 } }

    payment = @user.zakat_payments.last
    assert_equal 750, payment.amount
    assert_equal Date.current - 3, payment.due_on
    assert_redirected_to zakat_path
  end

  test "cannot remove another user's payment" do
    other = users(:family_member).zakat_payments.create!(due_on: Date.current, paid_on: Date.current, amount: 1, currency: "USD")

    delete zakat_payment_path(other)

    assert_response :not_found
    assert ZakatPayment.exists?(other.id)
  end
end
