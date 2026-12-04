# Gold and silver prices per gram, entered by the user for a date and currency.
# They are reference prices shared by the family (a price is not anyone's
# private data), and the nisab on any date uses the latest price on or before it.
class Zakat::MetalPricesController < ApplicationController
  def create
    price = Current.family.zakat_metal_prices.find_or_initialize_by(
      metal: price_params[:metal], date: price_params[:date], currency: price_params[:currency].presence || Current.family.primary_currency_code
    )
    price.price_per_gram = price_params[:price_per_gram]

    if price.save
      redirect_to edit_zakat_settings_path, notice: t(".success")
    else
      redirect_to edit_zakat_settings_path, alert: price.errors.full_messages.to_sentence
    end
  end

  def destroy
    Current.family.zakat_metal_prices.find(params[:id]).destroy!
    redirect_to edit_zakat_settings_path, notice: t(".success")
  end

  private
    def price_params
      params.require(:zakat_metal_price).permit(:metal, :date, :currency, :price_per_gram)
    end
end
