require "rails_helper"

RSpec.describe "Catalogue", type: :request do
  let(:user) { create(:user, zip_code: "69001") }

  it "exige d'être connecté" do
    get books_path
    expect(response).to redirect_to(new_session_path)
  end

  context "connecté" do
    before { sign_in(user) }

    it "affiche les livres des autres, sans les miens ni les livres perdus" do
      create(:book_copy, title: "Germinal")
      create(:book_copy, title: "Livre perdu", status: :lost)
      create(:book_copy, owner: user, title: "Mon propre livre")
      get books_path
      expect(response.body).to include("Germinal")
      expect(response.body).not_to include("Livre perdu")
      expect(response.body).not_to include("Mon propre livre")
    end

    it "filtre par titre ou auteur, catégorie, code postal et disponibilité" do
      voisin = create(:user, zip_code: "69001")
      loin = create(:user, zip_code: "75011")
      create(:book_copy, owner: voisin, title: "Germinal", author: "Émile Zola", category: "Roman")
      create(:book_copy, owner: loin, title: "Nana", author: "Émile Zola", category: "Roman")
      create(:book_copy, owner: voisin, title: "Astérix", author: "Goscinny", category: "BD & manga", status: :available_soon)

      get books_path, params: { q: "zola" }
      expect(response.body).to include("Germinal", "Nana")
      expect(response.body).not_to include("Astérix")

      get books_path, params: { zip_code: "69001" }
      expect(response.body).to include("Germinal", "Astérix")
      expect(response.body).not_to include("Nana")

      get books_path, params: { category: "BD & manga" }
      expect(response.body).to include("Astérix")
      expect(response.body).not_to include("Germinal")

      get books_path, params: { zip_code: "69001", available: "1" }
      expect(response.body).to include("Germinal")
      expect(response.body).not_to include("Astérix")
    end

    it "n'est pas sensible aux caractères spéciaux de LIKE" do
      create(:book_copy, title: "Germinal")
      get books_path, params: { q: "%" }
      expect(response.body).not_to include("Germinal")
    end

    it "affiche la fiche avec le formulaire de demande" do
      book = create(:book_copy, title: "Germinal")
      get book_path(book)
      expect(response.body).to include("Germinal", "Demander à l&#39;emprunter")
    end

    it "n'affiche pas le formulaire si j'ai déjà une demande en cours" do
      book = create(:book_copy)
      create(:borrow, book_copy: book, borrower: user)
      get book_path(book)
      expect(response.body).to include("déjà une demande en cours")
      expect(response.body).not_to include("Envoyer ma demande")
    end

    it "renvoie une 404 pour un livre perdu" do
      get book_path(create(:book_copy, status: :lost))
      expect(response).to have_http_status(:not_found)
    end
  end
end

RSpec.describe "Titre de page", type: :request do
  it "n'échappe pas deux fois les apostrophes" do
    user = create(:user)
    post session_path, params: { email_address: user.email_address, password: "motdepasse123" }
    get book_path(create(:book_copy, title: "L'Étranger"))
    expect(response.body).to include("<title>L&#39;Étranger · Sharespeare</title>")
  end
end

RSpec.describe "Bandeau « Vos demandes »", type: :request do
  let(:user) { create(:user, first_name: "Olga") }
  let(:bruno) { create(:user, first_name: "Bruno") }

  before { sign_in(user) }

  it "n'apparaît pas sans demande ni emprunt" do
    get books_path
    expect(response.body).not_to include('id="activity"')
  end

  it "montre les demandes à traiter et les emprunts en cours avec leur avancement" do
    create(:borrow, book_copy: create(:book_copy, owner: user, title: "Dune"), borrower: bruno)
    lent = create(:borrow, book_copy: create(:book_copy, owner: user, title: "Fondation"), borrower: bruno,
                           end_date: Date.current + 10)
    lent.accept!

    get books_path
    expect(response.body).to include('id="activity"', "Dune", "Fondation", 'role="progressbar"', "J-10")
  end
end

RSpec.describe "Pagination du catalogue", type: :request do
  it "affiche 24 livres par page, avec la navigation" do
    sign_in(create(:user))
    owner = create(:user)
    25.times { |i| create(:book_copy, owner:, title: "Livre #{i + 1}", created_at: i.minutes.ago) }

    get books_path
    expect(response.body.scan(/id="book_copy_\d+"/).size).to eq(24)
    expect(response.body).to include('aria-label="Pages"', "Suivant →")

    get books_path(page: 2)
    expect(response.body.scan(/id="book_copy_\d+"/).size).to eq(1)
    expect(response.body).to include("Livre 25")
  end
end

RSpec.describe "Couvertures stockées", type: :request do
  it "affiche la copie locale, jamais l'adresse d'origine" do
    sign_in(create(:user))
    book = create(:book_copy, cover_url: "https://covers.example.org/1.jpg")
    book.cover.attach(io: file_fixture("cover.jpg").open, filename: "couverture.jpg", content_type: "image/jpeg")

    get book_path(book)
    expect(response.body).to include("/rails/active_storage/")
    expect(response.body).not_to include("covers.example.org")
  end
end
