require "rails_helper"

RSpec.describe "Mes livres", type: :request do
  let(:user) { create(:user) }
  let(:valid_params) { { book_copy: { title: "Bel-Ami", author: "Guy de Maupassant", category: "Roman", isbn: "978-2-07-041306-4" } } }

  before { sign_in(user) }

  it "liste uniquement mes livres" do
    create(:book_copy, owner: user, title: "Mon livre")
    create(:book_copy, title: "Livre d'un autre")
    get my_book_copies_path
    expect(response.body).to include("Mon livre")
    expect(response.body).not_to include("Livre d&#39;un autre")
  end

  it "ajoute un livre à ma bibliothèque" do
    expect { post my_book_copies_path, params: valid_params }.to change(user.book_copies, :count).by(1)
    expect(response).to redirect_to(my_book_copies_path)
    expect(user.book_copies.last).to have_attributes(title: "Bel-Ami", isbn: "9782070413064", status: "available")
  end

  it "réaffiche le formulaire en cas d'erreur" do
    post my_book_copies_path, params: { book_copy: { title: "" } }
    expect(response).to have_http_status(:unprocessable_entity)
    expect(response.body).to include("Titre doit être rempli(e)")
  end

  it "modifie le statut de mon livre" do
    book = create(:book_copy, owner: user)
    patch my_book_copy_path(book), params: { book_copy: { status: "lost" } }
    expect(book.reload).to be_lost
  end

  it "ignore une tentative de passer le livre en « prêté » depuis le formulaire" do
    book = create(:book_copy, owner: user)
    patch my_book_copy_path(book), params: { book_copy: { status: "lent" } }
    expect(book.reload).to be_available
  end

  it "ne change pas le statut d'un livre prêté" do
    book = create(:book_copy, owner: user)
    create(:borrow, book_copy: book).accept!
    patch my_book_copy_path(book), params: { book_copy: { status: "available", title: "Nouveau titre" } }
    expect(book.reload).to have_attributes(status: "lent", title: "Nouveau titre")
  end

  it "supprime mon livre" do
    book = create(:book_copy, owner: user)
    expect { delete my_book_copy_path(book) }.to change(BookCopy, :count).by(-1)
  end

  it "refuse de supprimer un livre prêté" do
    book = create(:book_copy, owner: user)
    create(:borrow, book_copy: book).accept!
    expect { delete my_book_copy_path(book) }.not_to change(BookCopy, :count)
    follow_redirect!
    expect(response.body).to include("actuellement prêté")
  end

  it "interdit de modifier ou supprimer le livre d'un autre" do
    other = create(:book_copy)
    get edit_my_book_copy_path(other)
    expect(response).to have_http_status(:not_found)
    patch my_book_copy_path(other), params: { book_copy: { title: "Piraté" } }
    expect(response).to have_http_status(:not_found)
    delete my_book_copy_path(other)
    expect(response).to have_http_status(:not_found)
    expect(other.reload.title).not_to eq "Piraté"
  end
end

RSpec.describe "Ajout d'un livre par ISBN", type: :request do
  let(:user) { create(:user) }

  before { sign_in(user) }

  it "pré-remplit le formulaire avec les informations trouvées" do
    stub_google_books(body: fixture_json("google_books_letranger.json"))
    get lookup_my_book_copies_path, params: { isbn: "9782070360024" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Livre trouvé sur Google Books", 'value="L&#39;étranger"', 'value="Albert Camus"')
    expect(response.body).to include('<option selected="selected" value="Roman">')
    expect(BookCopy.count).to eq 0
  end

  it "prévient si j'ai déjà ce livre" do
    create(:book_copy, owner: user, isbn: "9782070360024")
    stub_google_books(body: fixture_json("google_books_letranger.json"))
    get lookup_my_book_copies_path, params: { isbn: "9782070360024" }
    expect(response.body).to include("Vous avez déjà un livre avec cet ISBN")
  end

  it "laisse remplir à la main si rien n'est trouvé" do
    stub_google_books
    stub_open_library
    get lookup_my_book_copies_path, params: { isbn: "9782070360024" }
    expect(response.body).to include("Aucun livre trouvé", 'value="9782070360024"')
  end

  it "reste utilisable si les services sont indisponibles" do
    stub_google_books(status: 500)
    stub_open_library(status: 500)
    get lookup_my_book_copies_path, params: { isbn: "9782070360024" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("indisponible pour le moment")
  end
end
