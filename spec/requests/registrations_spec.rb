require "rails_helper"

RSpec.describe "Inscription et connexion", type: :request do
  let(:params) do
    { user: { first_name: "Camille", last_name: "Martin", email_address: "camille@example.com",
              password: "motdepasse123", password_confirmation: "motdepasse123" } }
  end

  it "redirige un visiteur non connecté vers la connexion" do
    get root_path
    expect(response).to redirect_to(new_session_path)
  end

  it "affiche le formulaire d'inscription" do
    get new_registration_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Créer un compte")
  end

  it "crée le compte et connecte l'utilisateur" do
    expect { post registration_path, params: }.to change(User, :count).by(1)
    expect(response).to redirect_to(root_path)
    follow_redirect!
    expect(response.body).to include("Bienvenue sur Sharespeare")
  end

  it "réaffiche le formulaire avec les erreurs" do
    params[:user][:password_confirmation] = "autre"
    expect { post registration_path, params: }.not_to change(User, :count)
    expect(response).to have_http_status(:unprocessable_entity)
  end

  it "permet de se connecter avec un compte existant" do
    create(:user, email_address: "camille@example.com", password: "motdepasse123")
    post session_path, params: { email_address: "camille@example.com", password: "motdepasse123" }
    expect(response).to redirect_to(root_url)
  end
end
