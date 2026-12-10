require "rails_helper"

RSpec.describe Borrow do
  let(:book) { create(:book_copy) }
  let(:borrower) { create(:user) }
  let(:borrow) { create(:borrow, book_copy: book, borrower:) }

  it "est en attente à la création, et le prêteur est le propriétaire du livre" do
    expect(borrow).to be_pending
    expect(borrow.lender).to eq book.owner
  end

  describe "validations à la création" do
    it "refuse une date de fin avant la date de début" do
      b = build(:borrow, start_date: Date.current + 5, end_date: Date.current + 1)
      expect(b).not_to be_valid
      expect(b.errors[:end_date]).to be_present
    end

    it "refuse une date de début dans le passé" do
      b = build(:borrow, start_date: Date.yesterday)
      expect(b).not_to be_valid
      expect(b.errors[:start_date]).to be_present
    end

    it "accepte une date de début aujourd'hui ou plus tard" do
      expect(build(:borrow, start_date: Date.current + 3, end_date: Date.current + 10)).to be_valid
    end

    it "refuse que le propriétaire emprunte son propre livre" do
      b = build(:borrow, book_copy: book, borrower: book.owner)
      expect(b).not_to be_valid
      expect(b.errors[:borrower]).to be_present
    end

    it "refuse un livre qui n'est pas disponible" do
      book.lost!
      expect(build(:borrow, book_copy: book)).not_to be_valid
    end

    it "refuse une deuxième demande en cours du même emprunteur pour le même livre" do
      borrow
      expect(build(:borrow, book_copy: book, borrower:)).not_to be_valid
    end

    it "autorise plusieurs emprunteurs à demander le même livre" do
      borrow
      expect(build(:borrow, book_copy: book)).to be_valid
    end
  end

  describe "statut de l'exemplaire (TODO de l'ancienne app)" do
    it "passe le livre en « prêté » quand l'emprunt est accepté" do
      borrow.accept!
      expect(book.reload).to be_lent
    end

    it "remet le livre disponible quand l'emprunt est terminé" do
      borrow.accept!
      borrow.finish!
      expect(book.reload).to be_available
    end

    it "remet le livre disponible quand un emprunt accepté est annulé" do
      borrow.accept!
      borrow.cancel!
      expect(book.reload).to be_available
    end

    it "ne touche pas au livre quand une demande en attente est refusée" do
      borrow.decline!
      expect(book.reload).to be_available
    end

    it "ne rend pas disponible un livre prêté à quelqu'un d'autre quand une autre demande est refusée" do
      other = create(:borrow, book_copy: book)
      borrow.accept!
      other.decline!
      expect(book.reload).to be_lent
    end

    it "n'écrase pas un statut choisi par le propriétaire quand une demande est refusée" do
      borrow
      book.update!(status: :available_soon)
      borrow.decline!
      expect(book.reload).to be_available_soon
    end
  end

  describe "transitions" do
    it "n'accepte pas une deuxième demande quand le livre est déjà prêté" do
      other = create(:borrow, book_copy: book)
      borrow.accept!
      expect { other.accept! }.to raise_error(ActiveRecord::RecordInvalid)
      expect(other.reload).to be_pending
    end

    it "refuse de terminer un emprunt qui n'a pas été accepté" do
      expect { borrow.finish! }.to raise_error(ActiveRecord::RecordInvalid, /ne peut pas passer/)
    end

    it "refuse de modifier un emprunt terminé" do
      borrow.accept!
      borrow.finish!
      expect { borrow.cancel! }.to raise_error(ActiveRecord::RecordInvalid)
    end

    it "indique les transitions possibles" do
      expect(borrow.can_transition_to?(:accepted)).to be true
      expect(borrow.can_transition_to?(:finished)).to be false
    end

    it "garantit en base un seul emprunt accepté par livre" do
      other = create(:borrow, book_copy: book)
      borrow.update_column(:status, "accepted")
      expect { other.update_column(:status, "accepted") }.to raise_error(ActiveRecord::RecordNotUnique)
    end
  end

  describe "avancement" do
    let(:borrow) { build(:borrow, start_date: Date.new(2027, 1, 1), end_date: Date.new(2027, 1, 10), status: "accepted") }

    it "calcule les jours restants et la part écoulée" do
      expect(borrow.days_left(Date.new(2027, 1, 6))).to eq(4)
      expect(borrow.elapsed_ratio(Date.new(2027, 1, 5))).to eq(0.5)
      expect(borrow.elapsed_ratio(Date.new(2026, 12, 20))).to eq(0.0)
      expect(borrow.elapsed_ratio(Date.new(2027, 2, 1))).to eq(1.0)
    end

    it "est en retard après la date de retour, seulement s'il est en cours" do
      expect(borrow.overdue?(Date.new(2027, 1, 10))).to be(false)
      expect(borrow.overdue?(Date.new(2027, 1, 11))).to be(true)
      borrow.status = "finished"
      expect(borrow.overdue?(Date.new(2027, 1, 11))).to be(false)
    end
  end
end
