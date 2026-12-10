require "rails_helper"

RSpec.describe "Mon profil", type: :request do
  include ActiveJob::TestHelper

  let(:user) { create(:user, first_name: "Olga", email_address: "olga@example.com", password: "motdepasse123") }

  it "exige d'être connecté" do
    get edit_profile_path
    expect(response).to redirect_to(new_session_path)
  end

  context "connecté" do
    before { sign_in(user) }

    it "affiche les deux formulaires" do
      get edit_profile_path
      expect(response.body).to include('id="profile_form"', 'id="credentials_form"', "Profil public")
    end

    describe "profil public" do
      it "met à jour le nom, la ville et la présentation" do
        patch profile_path, params: { user: { city: "Lyon 3e", description: "J'aime Camus." } }
        expect(response).to redirect_to(reader_path(user))
        expect(user.reload).to have_attributes(city: "Lyon 3e", description: "J'aime Camus.")
      end

      it "réaffiche le formulaire avec les erreurs" do
        patch profile_path, params: { user: { first_name: "", zip_code: "123" } }
        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.body).to include("Prénom doit être rempli(e)")
        expect(user.reload.first_name).to eq("Olga")
      end

      it "ajoute puis supprime une photo de profil" do
        patch profile_path, params: { user: { avatar: fixture_file_upload("avatar.png", "image/png") } }
        expect(user.reload.avatar).to be_attached

        get reader_path(user)
        expect(response.body).to include("/rails/active_storage/representations/")

        patch profile_path, params: { user: { remove_avatar: "1" } }
        perform_enqueued_jobs
        expect(user.reload.avatar).not_to be_attached
      end

      it "refuse un fichier qui n'est pas une image" do
        patch profile_path, params: { user: { avatar: fixture_file_upload("not_an_image.txt", "text/plain") } }
        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.body).to include("doit être une image JPEG, PNG ou WebP")
        expect(user.reload.avatar).not_to be_attached
      end

      it "ignore l'e-mail et le mot de passe" do
        patch profile_path, params: { user: { first_name: "Olga", email_address: "pirate@example.com", password: "nouveaumdp1" } }
        expect(user.reload.email_address).to eq("olga@example.com")
        expect(user.authenticate("motdepasse123")).to be_truthy
      end
    end

    describe "identifiants" do
      def update_credentials(**attrs)
        patch credentials_profile_path, params: { user: { email_address: user.email_address, current_password: "motdepasse123" }.merge(attrs) }
      end

      it "refuse sans le bon mot de passe actuel" do
        update_credentials(email_address: "nouvelle@example.com", current_password: "mauvais")
        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.body).to include("Le mot de passe actuel est incorrect.")
        expect(user.reload.email_address).to eq("olga@example.com")
      end

      it "change l'adresse e-mail en gardant le mot de passe" do
        update_credentials(email_address: "Nouvelle@Example.com ", password: "", password_confirmation: "")
        expect(response).to redirect_to(edit_profile_path)
        expect(user.reload.email_address).to eq("nouvelle@example.com")
        expect(user.authenticate("motdepasse123")).to be_truthy
      end

      it "refuse une adresse déjà prise" do
        create(:user, email_address: "prise@example.com")
        update_credentials(email_address: "prise@example.com")
        expect(response).to have_http_status(:unprocessable_entity)
        expect(user.reload.email_address).to eq("olga@example.com")
      end

      it "exige la confirmation du nouveau mot de passe" do
        update_credentials(password: "nouveaumdp1", password_confirmation: "")
        expect(response).to have_http_status(:unprocessable_entity)
        expect(user.reload.authenticate("motdepasse123")).to be_truthy
      end

      it "change le mot de passe et déconnecte les autres appareils" do
        other_device = user.sessions.create!
        update_credentials(password: "nouveaumdp1", password_confirmation: "nouveaumdp1")
        expect(response).to redirect_to(edit_profile_path)
        expect(user.reload.authenticate("nouveaumdp1")).to be_truthy
        expect(Session.exists?(other_device.id)).to be(false)
        expect(user.sessions.count).to eq(1)
      end

      it "signale quand rien ne change" do
        update_credentials
        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.body).to include("Rien à modifier")
      end
    end
  end
end

RSpec.describe "Page d'un lecteur", type: :request do
  let(:user) { create(:user) }
  let(:reader) { create(:user, first_name: "Bruno", last_name: "Durand", description: "Fan de Zola.", zip_code: "69100") }

  before { sign_in(user) }

  it "montre sa présentation et ses livres, sans son code postal ni ses livres perdus" do
    create(:book_copy, owner: reader, title: "Germinal")
    create(:book_copy, owner: reader, title: "Livre perdu", status: :lost)
    get reader_path(reader)
    expect(response.body).to include("Bruno Durand", "Fan de Zola.", "Germinal")
    expect(response.body).not_to include("Livre perdu")
    expect(response.body).not_to include("69100")
    expect(edit_links_in_page).to be_empty
  end

  it "propose de modifier son propre profil" do
    get reader_path(user)
    expect(edit_links_in_page).to be_present
  end

  # Liens « Modifier » dans le contenu de la page, hors menu du compte.
  def edit_links_in_page = Nokogiri::HTML5(response.body).css("main a[href='#{edit_profile_path}']")

  it "est accessible depuis la fiche d'un livre" do
    book = create(:book_copy, owner: reader)
    get book_path(book)
    expect(response.body).to include(reader_path(reader))
  end
end

RSpec.describe "Suppression de compte", type: :request do
  let(:user) { create(:user, password: "motdepasse123") }
  let(:other) { create(:user) }

  before { sign_in(user) }

  it "exige le mot de passe actuel" do
    expect { delete profile_path, params: { user: { current_password: "mauvais" } } }.not_to change(User, :count)
    expect(response).to have_http_status(:unprocessable_entity)
    expect(response.body).to include("Le mot de passe actuel est incorrect.")
  end

  it "est refusée tant qu'un livre est prêté" do
    create(:borrow, borrower: user).accept!
    expect { delete profile_path, params: { user: { current_password: "motdepasse123" } } }.not_to change(User, :count)
    expect(response.body).to include("Le compte pourra être supprimé une fois les livres rendus.")
  end

  it "supprime le compte et tout ce qui en dépend, puis déconnecte" do
    my_book = create(:book_copy, owner: user)
    create(:borrow, book_copy: my_book, borrower: other)
    create(:borrow, borrower: user).tap(&:accept!).tap(&:finish!)
    rated = create(:book_copy, owner: other)
    create(:rating, user:, book_copy: rated, score: 5)
    user.bookmarks.create!(book_copy: rated)
    user.follows_given.create!(followed: other)
    other.follows_given.create!(followed: user)

    expect { delete profile_path, params: { user: { current_password: "motdepasse123" } } }
      .to change(User, :count).by(-1).and change(BookCopy, :count).by(-1).and change(Follow, :count).by(-2)
    expect(response).to redirect_to(root_path)
    expect(rated.reload.ratings_count).to eq(0)
    expect(Bookmark.count).to eq(0)

    get books_path
    expect(response).to redirect_to(new_session_path)
  end
end
