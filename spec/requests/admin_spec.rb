require "rails_helper"

RSpec.describe "Back-office", type: :request do
  let(:admin) { create(:user, admin: true, first_name: "Philippe") }
  let(:reader) { create(:user, first_name: "Bruno", last_name: "Durand", email_address: "bruno@example.com") }

  it "est invisible pour un lecteur ordinaire" do
    sign_in(reader)
    [ admin_root_path, admin_users_path, admin_book_copies_path, admin_borrows_path ].each do |path|
      get path
      expect(response).to have_http_status(:not_found), path
    end
    get books_path
    expect(response.body).not_to include(admin_root_path)
  end

  context "en admin" do
    before { sign_in(admin) }

    it "affiche le tableau de bord, avec les prêts en retard" do
      borrow = create(:borrow, end_date: Date.current + 1).tap(&:accept!)
      borrow.update_columns(end_date: Date.yesterday)
      get admin_root_path
      expect(response.body).to include("Tableau de bord", "1 prêt en retard")
    end

    it "cherche un lecteur et affiche sa fiche" do
      reader
      create(:user, first_name: "Olga")
      get admin_users_path(q: "durand")
      expect(response.body).to include("bruno@example.com")
      expect(response.body).not_to include("Olga")

      get admin_user_path(reader)
      expect(response.body).to include("Bruno Durand", "Rendre admin")
    end

    it "donne et retire les droits admin, sauf à soi-même" do
      patch toggle_admin_admin_user_path(reader)
      expect(reader.reload).to be_admin
      patch toggle_admin_admin_user_path(reader)
      expect(reader.reload).not_to be_admin

      patch toggle_admin_admin_user_path(admin)
      expect(admin.reload).to be_admin
    end

    it "filtre et retire un livre, sauf s'il est prêté" do
      book = create(:book_copy, title: "Germinal")
      lent = create(:borrow, book_copy: create(:book_copy, title: "Nana")).tap(&:accept!).book_copy
      get admin_book_copies_path(q: "germ")
      expect(response.body).to include("Germinal")
      expect(response.body).not_to include("Nana")

      expect { delete admin_book_copy_path(book) }.to change(BookCopy, :count).by(-1)
      expect { delete admin_book_copy_path(lent) }.not_to change(BookCopy, :count)
    end

    it "liste les emprunts par statut" do
      create(:borrow, book_copy: create(:book_copy, title: "Germinal"))
      get admin_borrows_path(status: :pending)
      expect(response.body).to include("Germinal")
      get admin_borrows_path(status: :finished)
      expect(response.body).not_to include("Germinal")
    end
  end
end
