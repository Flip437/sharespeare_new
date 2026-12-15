# Mentions légales et politique de confidentialité, accessibles à tous.
class LegalController < ApplicationController
  allow_unauthenticated_access

  before_action { @legal = Rails.configuration.x.legal }

  def notice
  end

  def privacy
  end
end
