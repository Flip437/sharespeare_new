require "rails_helper"

RSpec.describe "Emprunts", type: :request do
  let(:owner) { create(:user, first_name: "Olga") }
  let(:borrower) { create(:user, first_name: "Bruno") }
  let(:book) { create(:book_copy, owner:, title: "Germinal") }
  let(:dates) { { start_date: Date.current, end_date: Date.current + 14, message: "Merci !" } }

  describe "demande d'emprunt" do
    before { sign_in(borrower) }

    it "crée une demande en attente" do
      expect { post book_borrows_path(book), params: { borrow: dates } }.to change(Borrow, :count).by(1)
      expect(Borrow.last).to have_attributes(borrower:, book_copy: book, status: "pending")
      expect(response).to redirect_to(borrows_path(tab: :sent))
    end

    it "prévient le propriétaire par e-mail" do
      expect { post book_borrows_path(book), params: { borrow: dates } }
        .to have_enqueued_mail(BorrowMailer, :request_received)
    end

    it "réaffiche la fiche avec les erreurs" do
      post book_borrows_path(book), params: { borrow: dates.merge(start_date: Date.yesterday) }
      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("ne peut pas être dans le passé")
    end

    it "refuse d'emprunter son propre livre" do
      sign_in(owner)
      expect { post book_borrows_path(book), params: { borrow: dates } }.not_to change(Borrow, :count)
      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe "liste" do
    it "sépare mes demandes et les demandes reçues" do
      create(:borrow, book_copy: book, borrower:)
      create(:borrow, book_copy: create(:book_copy, owner: borrower, title: "Nana"))

      sign_in(borrower)
      get borrows_path
      expect(response.body).to include("Germinal")
      expect(response.body).not_to include("Nana")

      get borrows_path(tab: :received)
      expect(response.body).to include("Nana")
      expect(response.body).not_to include("Germinal")
    end
  end

  describe "cycle de vie" do
    let!(:borrow) { create(:borrow, book_copy: book, borrower:) }

    it "prévient l'emprunteur de l'acceptation, du refus, mais pas du retour" do
      sign_in(owner)
      expect { patch accept_borrow_path(borrow) }.to have_enqueued_mail(BorrowMailer, :accepted)
      expect { patch finish_borrow_path(borrow) }.not_to have_enqueued_mail

      other = create(:borrow, book_copy: create(:book_copy, owner:), borrower:)
      expect { patch decline_borrow_path(other) }.to have_enqueued_mail(BorrowMailer, :declined)
    end

    it "prévient l'autre partie d'une annulation" do
      sign_in(borrower)
      expect { patch cancel_borrow_path(borrow) }
        .to have_enqueued_mail(BorrowMailer, :cancelled).with(params: { borrow:, cancelled_by: borrower }, args: [])
    end

    it "n'envoie rien quand la transition échoue" do
      borrow.decline!
      sign_in(owner)
      expect { patch accept_borrow_path(borrow) }.not_to have_enqueued_mail
    end

    it "le propriétaire accepte puis marque le livre rendu" do
      sign_in(owner)
      patch accept_borrow_path(borrow)
      expect(borrow.reload).to be_accepted
      expect(book.reload).to be_lent

      patch finish_borrow_path(borrow)
      expect(borrow.reload).to be_finished
      expect(book.reload).to be_available
    end

    it "le propriétaire refuse" do
      sign_in(owner)
      patch decline_borrow_path(borrow)
      expect(borrow.reload).to be_declined
    end

    it "l'emprunteur annule sa demande en attente" do
      sign_in(borrower)
      patch cancel_borrow_path(borrow)
      expect(borrow.reload).to be_cancelled
    end

    it "le propriétaire annule un prêt accepté qui n'a pas eu lieu" do
      borrow.accept!
      sign_in(owner)
      patch cancel_borrow_path(borrow)
      expect(borrow.reload).to be_cancelled
      expect(book.reload).to be_available
    end

    it "l'emprunteur ne peut pas annuler un prêt déjà accepté" do
      borrow.accept!
      sign_in(borrower)
      patch cancel_borrow_path(borrow)
      expect(response).to have_http_status(:not_found)
      expect(borrow.reload).to be_accepted
    end

    it "l'emprunteur ne peut pas accepter sa propre demande" do
      sign_in(borrower)
      patch accept_borrow_path(borrow)
      expect(response).to have_http_status(:not_found)
      expect(borrow.reload).to be_pending
    end

    it "un tiers ne peut rien faire" do
      sign_in(create(:user))
      %i[accept decline finish cancel].each do |action|
        patch public_send("#{action}_borrow_path", borrow)
        expect(response).to have_http_status(:not_found)
      end
      expect(borrow.reload).to be_pending
    end

    it "affiche une erreur pour une transition impossible" do
      sign_in(owner)
      patch finish_borrow_path(borrow)
      expect(response).to redirect_to(borrows_path(tab: :received))
      follow_redirect!
      expect(response.body).to include("ne peut pas passer")
      expect(borrow.reload).to be_pending
    end
  end
end
