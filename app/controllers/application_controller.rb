class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  before_action :set_locale
  before_action :set_current_user

  def default_url_options
    { locale: I18n.locale }
  end

  private

  def set_current_user
    @current_user = User.first_or_create!(email: "dev@example.com", name: "Dev")
  end
  def set_locale
    I18n.locale = params[:locale] || I18n.default_locale
  end
end
