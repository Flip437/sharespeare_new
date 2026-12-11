# Choix du visiteur sur les cookies publicitaires (accord exigé par la CNIL).
# Les cookies indispensables (session, CSRF, ce choix) n'en ont pas besoin.
module CookieConsent
  extend ActiveSupport::Concern

  CHOICES = %w[accepted refused].freeze
  DURATION = 6.months

  included do
    helper_method :cookie_consent, :ads_allowed?
  end

  private

  # "accepted", "refused", ou nil tant que le visiteur n'a pas choisi.
  def cookie_consent
    cookies[:cookie_consent].presence_in(CHOICES)
  end

  # À vérifier avant d'inclure le moindre script publicitaire.
  def ads_allowed? = cookie_consent == "accepted"

  def store_cookie_consent(choice)
    cookies[:cookie_consent] = { value: choice, expires: DURATION, same_site: :lax, httponly: true }
  end
end
