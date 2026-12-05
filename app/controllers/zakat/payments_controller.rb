# Marks the Zakat of one hawl anniversary as paid, for the signed-in user only.
class Zakat::PaymentsController < ApplicationController
  include ZakatLocale

  def create
    payment = Current.user.zakat_payments.find_or_initialize_by(due_on: payment_params[:due_on])
    payment.assign_attributes(
      amount: payment_params[:amount],
      paid_on: payment_params[:paid_on].presence || Date.current,
      currency: Current.family.primary_currency_code
    )

    if payment.save
      redirect_to zakat_path, notice: t(".success")
    else
      redirect_to zakat_path, alert: payment.errors.full_messages.to_sentence
    end
  end

  def destroy
    Current.user.zakat_payments.find(params[:id]).destroy!
    redirect_to zakat_path, notice: t(".success")
  end

  private
    def payment_params
      params.require(:zakat_payment).permit(:due_on, :paid_on, :amount)
    end
end
