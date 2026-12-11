# Page « Cookies » et enregistrement du choix (depuis le bandeau ou la page).
class CookieConsentsController < ApplicationController
  allow_unauthenticated_access

  def show
  end

  def update
    choice = params[:choice].presence_in(CookieConsent::CHOICES)
    return head :bad_request unless choice

    store_cookie_consent(choice)
    redirect_back_or_to root_path, notice: t(".#{choice}"), status: :see_other
  end
end
