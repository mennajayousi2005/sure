class Zakat::SettingsController < ApplicationController
  include ZakatLocale

  def edit
    @setting = ZakatSetting.for(Current.user)
    load_page_data
  end

  def update
    @setting = ZakatSetting.for(Current.user)
    @setting.assign_attributes(setting_params)
    @setting.excluded_account_ids = allowed_excluded_ids

    if @setting.save
      redirect_to zakat_path, notice: t(".success")
    else
      load_page_data
      render :edit, status: :unprocessable_entity
    end
  end

  private
    def load_page_data
      @accounts = Current.user.finance_accounts.visible.includes(:accountable, :zakat_account_setting).alphabetically.to_a
      @writable_ids = Current.user.finance_accounts.writable_by(Current.user).pluck(:id).to_set
      @metal_prices = Current.family.zakat_metal_prices.order(date: :desc, metal: :asc).limit(20)
      @classifier = Zakat::Classifier.new(@setting)
    end

    def setting_params
      params.require(:zakat_setting).permit(:nisab_standard, :hawl_method, :year_type, :debt_method, :hawl_start_date, :jewelry_zakatable)
    end

    def allowed_excluded_ids
      requested = Array(params.dig(:zakat_setting, :excluded_account_ids)).reject(&:blank?)
      Current.user.finance_accounts.where(id: requested).pluck(:id)
    end
end
