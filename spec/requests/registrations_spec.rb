require "rails_helper"

RSpec.describe "Inscription et connexion", type: :request do
  let(:params) do
    { user: { first_name: "Camille", last_name: "Martin", email_address: "camille@example.com",
              password: "motdepasse123", password_confirmation: "motdepasse123" } }
  end

  it "redirige un visiteur non connecté vers la connexion" do
    get books_path
    expect(response).to redirect_to(new_session_path)
  end

  it "affiche le formulaire d'inscription" do
    get new_registration_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Créer un compte")
  end

  it "crée le compte et connecte l'utilisateur" do
    expect { post registration_path, params: }.to change(User, :count).by(1)
    expect(response).to redirect_to(books_path)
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
    expect(response).to redirect_to(books_url)
  end
end

RSpec.describe "Pages d'authentification", type: :request do
  it "affiche un message en français si la connexion échoue" do
    post session_path, params: { email_address: "personne@example.com", password: "mauvais" }
    follow_redirect!
    expect(response.body).to include("Adresse e-mail ou mot de passe incorrect")
  end

  it "affiche la page de mot de passe oublié en français" do
    get new_password_path
    expect(response.body).to include("Mot de passe oublié", "Recevoir le lien")
  end

  it "envoie l'e-mail de réinitialisation en français" do
    user = create(:user)
    expect { post passwords_path, params: { email_address: user.email_address } }
      .to have_enqueued_mail(PasswordsMailer, :reset)
    mail = PasswordsMailer.reset(user)
    expect(mail.subject).to eq "Réinitialisation de votre mot de passe Sharespeare"
    expect(mail.text_part.body.to_s).to include("Bonjour Camille")
  end
end

RSpec.describe "Page d'accueil", type: :request do
  it "présente Sharespeare aux visiteurs" do
    create(:book_copy)
    get root_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Vos voisins aimeraient les lire", new_registration_path, "Comment ça marche")
  end

  it "envoie les lecteurs connectés vers le catalogue" do
    user = create(:user)
    sign_in(user)
    get root_path
    expect(response).to redirect_to(books_path)
  end
end
