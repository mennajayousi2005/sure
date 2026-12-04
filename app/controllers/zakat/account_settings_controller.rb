class Zakat::AccountSettingsController < ApplicationController
  before_action :set_account

  def update
    setting = @account.zakat_account_setting || @account.build_zakat_account_setting
    if setting.update(setting_params)
      redirect_to zakat_path, notice: t(".success")
    else
      redirect_to zakat_path, alert: setting.errors.full_messages.to_sentence
    end
  end

  private
    def set_account
      @account = Current.user.finance_accounts.writable_by(Current.user).find(params[:id])
    end

    def setting_params
      params.require(:zakat_account_setting).permit(:usage, :annual_due_amount)
    end
end
