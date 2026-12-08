require "rails_helper"

RSpec.describe BookCopy do
  it "a une factory valide et est disponible par défaut" do
    book = create(:book_copy)
    expect(book).to be_available
  end

  it "exige titre et auteur" do
    book = build(:book_copy, title: "", author: "")
    expect(book).not_to be_valid
    expect(book.errors).to include(:title, :author)
  end

  it "refuse un statut inconnu" do
    expect(build(:book_copy, status: "vendu")).not_to be_valid
  end

  describe "ISBN" do
    it "normalise et accepte un ISBN-13 ou ISBN-10" do
      expect(build(:book_copy, isbn: "978-2-07-036024-5")).to be_valid
      expect(build(:book_copy, isbn: "2-07-036024-x").isbn).to eq "207036024X"
    end

    it "refuse un ISBN mal formé" do
      book = build(:book_copy, isbn: "1234")
      expect(book).not_to be_valid
      expect(book.errors[:isbn].first).to include("10 ou 13")
    end
  end

  describe "#borrowable_by?" do
    let(:book) { create(:book_copy) }

    it "est vrai pour un autre utilisateur si le livre est disponible" do
      expect(book.borrowable_by?(create(:user))).to be true
    end

    it "est faux pour le propriétaire" do
      expect(book.borrowable_by?(book.owner)).to be false
    end

    it "est faux si le livre n'est pas disponible" do
      book.lost!
      expect(book.borrowable_by?(create(:user))).to be false
    end
  end

  describe "suppression" do
    it "est possible quand le livre n'est pas prêté" do
      book = create(:book_copy)
      create(:borrow, book_copy: book)
      expect { book.destroy }.to change(described_class, :count).by(-1).and change(Borrow, :count).by(-1)
    end

    it "est refusée quand le livre est prêté" do
      book = create(:book_copy)
      create(:borrow, book_copy: book).accept!
      expect(book.reload.destroy).to be false
      expect(book.errors[:base]).to include("Ce livre est actuellement prêté, il ne peut pas être supprimé")
    end
  end
end

RSpec.describe BookCopy, "statut et emprunts" do
  it "refuse de passer un livre en « prêté » sans emprunt accepté" do
    book = create(:book_copy)
    expect(book.update(status: :lent)).to be false
  end

  it "refuse de changer le statut d'un livre prêté" do
    book = create(:book_copy)
    create(:borrow, book_copy: book).accept!
    expect(book.reload.update(status: :available)).to be false
  end

  it "refuse une catégorie inconnue" do
    expect(build(:book_copy, category: "Inconnue")).not_to be_valid
  end
end
