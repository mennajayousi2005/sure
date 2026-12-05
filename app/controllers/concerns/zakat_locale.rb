# Lets a user read the Zakat pages in Arabic without switching the rest of the
# app, which has no Arabic translation. The choice is kept in the session and
# applies only to controllers that include this concern; it runs inside
# Localize#switch_locale, so it overrides the user's locale for these pages.
module ZakatLocale
  extend ActiveSupport::Concern

  LOCALES = %w[en ar].freeze

  included do
    around_action :switch_zakat_locale
    helper_method :zakat_arabic?
  end

  private
    def switch_zakat_locale(&action)
      session[:zakat_locale] = params[:zakat_locale] if LOCALES.include?(params[:zakat_locale])

      if zakat_arabic_requested?
        I18n.with_locale(:ar, &action)
      else
        action.call
      end
    end

    def zakat_arabic_requested?
      session[:zakat_locale] == "ar"
    end

    def zakat_arabic?
      I18n.locale == :ar
    end
end
