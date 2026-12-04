class Zakat::SettingsController < ApplicationController
  def edit
    @setting = ZakatSetting.for(Current.user)
  end

  def update
    @setting = ZakatSetting.for(Current.user)
    @setting.assign_attributes(setting_params)
    @setting.excluded_account_ids = allowed_excluded_ids

    if @setting.save
      redirect_to zakat_path, notice: "Zakat settings updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private
    def setting_params
      params.require(:zakat_setting).permit(:nisab_standard, :hawl_method, :year_type, :debt_method, :hawl_start_date)
    end

    def allowed_excluded_ids
      requested = Array(params.dig(:zakat_setting, :excluded_account_ids)).reject(&:blank?)
      Current.user.finance_accounts.where(id: requested).pluck(:id)
    end
end
