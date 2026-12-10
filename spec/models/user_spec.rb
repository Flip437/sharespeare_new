require "rails_helper"

RSpec.describe User do
  it "a une factory valide" do
    expect(build(:user)).to be_valid
  end

  it "normalise l'e-mail" do
    expect(create(:user, email_address: "  Camille@Example.COM ").email_address).to eq "camille@example.com"
  end

  it "refuse un e-mail déjà utilisé, quelle que soit la casse" do
    create(:user, email_address: "camille@example.com")
    expect(build(:user, email_address: "CAMILLE@example.com")).not_to be_valid
  end

  it "exige prénom et nom" do
    user = build(:user, first_name: "", last_name: "")
    expect(user).not_to be_valid
    expect(user.errors).to include(:first_name, :last_name)
  end

  it "exige un mot de passe d'au moins 8 caractères" do
    expect(build(:user, password: "court")).not_to be_valid
  end

  it "valide le format du code postal" do
    expect(build(:user, zip_code: "69 001")).to be_valid
    expect(build(:user, zip_code: "6900")).not_to be_valid
  end

  it "retrouve les emprunts faits sur ses livres" do
    owner = create(:user)
    borrow = create(:borrow, book_copy: create(:book_copy, owner:))
    expect(owner.lendings).to contain_exactly(borrow)
    expect(borrow.borrower.borrows).to contain_exactly(borrow)
  end

  describe "#destroy_account!" do
    it "supprime aussi ses livres" do
      owner = create(:book_copy).owner
      expect { owner.destroy_account! }.to change(BookCopy, :count).by(-1)
    end

    it "refuse tant qu'un de ses livres est prêté" do
      borrow = create(:borrow).tap(&:accept!)
      expect { borrow.lender.destroy_account! }.to raise_error(ActiveRecord::RecordNotDestroyed)
      expect(User.exists?(borrow.lender.id)).to be(true)
    end
  end
end
