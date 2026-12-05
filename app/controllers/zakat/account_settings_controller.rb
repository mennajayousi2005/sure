class Zakat::AccountSettingsController < ApplicationController
  include ZakatLocale

  before_action :set_account

  def update
    setting = @account.zakat_account_setting || @account.build_zakat_account_setting
    if setting.update(setting_params)
      redirect_to edit_zakat_settings_path(anchor: "accounts"), notice: t(".success", account: @account.name)
    else
      redirect_to edit_zakat_settings_path(anchor: "accounts"), alert: setting.errors.full_messages.to_sentence
    end
  end

  private
    # Only accounts the user may change: classifying an account changes the
    # Zakat of everyone who counts it, so read-only shares cannot do it.
    def set_account
      @account = Current.user.finance_accounts.writable_by(Current.user).find(params[:id])
    end

    def setting_params
      params.require(:zakat_account_setting).permit(:usage, :zakatable_percent, :annual_due_amount)
    end
end
