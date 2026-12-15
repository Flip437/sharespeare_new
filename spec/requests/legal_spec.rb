require "rails_helper"

RSpec.describe "Pages légales", type: :request do
  it "affiche les mentions légales et la politique de confidentialité sans être connecté" do
    get legal_notice_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Hébergement")

    get privacy_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Vos droits", "supprimer votre compte")
  end

  it "les relie depuis le pied de page" do
    get root_path
    expect(response.body).to include(%(href="#{legal_notice_path}"), %(href="#{privacy_path}"))
  end

  it "ne charge plus de police depuis Google" do
    get root_path
    expect(response.body).not_to include("fonts.googleapis.com")
    expect(response.body).to include("/fonts/fraunces-normal-latin.woff2")
  end
end
