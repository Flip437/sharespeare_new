require "rails_helper"

RSpec.describe "Consentement aux cookies", type: :request do
  it "affiche le bandeau tant que le visiteur n'a pas choisi" do
    get root_path
    expect(response.body).to include('id="cookie_banner"')
  end

  it "ne l'affiche pas sur la page Cookies elle-même" do
    get cookie_consent_path
    expect(response.body).not_to include('id="cookie_banner"')
    expect(response.body).to include("pas encore fait de choix")
  end

  it "retient un refus, puis le bandeau disparaît" do
    patch cookie_consent_path, params: { choice: "refused" }, headers: { "HTTP_REFERER" => root_url }
    expect(response).to redirect_to(root_url)
    expect(cookies[:cookie_consent]).to eq("refused")

    get root_path
    expect(response.body).not_to include('id="cookie_banner"')
  end

  it "permet de changer d'avis depuis la page Cookies" do
    patch cookie_consent_path, params: { choice: "refused" }
    patch cookie_consent_path, params: { choice: "accepted" }
    get cookie_consent_path
    expect(response.body).to include("Vous avez accepté les cookies publicitaires.")
  end

  it "rejette un choix inconnu" do
    patch cookie_consent_path, params: { choice: "peut-être" }
    expect(response).to have_http_status(:bad_request)
    expect(cookies[:cookie_consent]).to be_blank
  end
end
