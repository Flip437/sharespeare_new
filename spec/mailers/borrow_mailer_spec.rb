require "rails_helper"

RSpec.describe BorrowMailer do
  let(:lender) { create(:user, first_name: "Olga", last_name: "Petit", email_address: "olga@example.com") }
  let(:borrower) { create(:user, first_name: "Bruno", last_name: "Durand", email_address: "bruno@example.com") }
  let(:book) { create(:book_copy, owner: lender, title: "L'Étranger") }
  let(:borrow) do
    create(:borrow, book_copy: book, borrower:, start_date: Date.new(2027, 3, 1), end_date: Date.new(2027, 3, 15),
                    message: "Je le rends vite, promis.")
  end

  around { |example| travel_to(Date.new(2027, 2, 1)) { example.run } }

  def text_of(mail) = mail.text_part.decoded
  def html_of(mail) = mail.html_part.decoded

  describe "#request_received" do
    let(:mail) { described_class.with(borrow:).request_received }

    it "prévient le propriétaire, avec l'emprunteur en Reply-To" do
      expect(mail.to).to eq([ "olga@example.com" ])
      expect(mail.reply_to).to eq([ "bruno@example.com" ])
      expect(mail.subject).to eq("Bruno aimerait emprunter « L'Étranger »")
    end

    it "reprend les dates, le message et le lien vers les demandes reçues" do
      expect(text_of(mail)).to include("Bruno Durand aimerait emprunter « L'Étranger » du 1 mars 2027 au 15 mars 2027.")
      expect(text_of(mail)).to include("Je le rends vite, promis.")
      expect(text_of(mail)).to include("http://example.com/borrows?tab=received")
      expect(html_of(mail)).to include("L&#39;Étranger").and include("Répondre à la demande")
    end
  end

  describe "#accepted" do
    let(:mail) { described_class.with(borrow:).accepted }

    it "prévient l'emprunteur, avec le propriétaire en Reply-To" do
      expect(mail.to).to eq([ "bruno@example.com" ])
      expect(mail.reply_to).to eq([ "olga@example.com" ])
      expect(mail.subject).to eq("Bonne nouvelle : Olga vous prête « L'Étranger »")
      expect(text_of(mail)).to include("Olga Petit a accepté de vous prêter")
    end
  end

  describe "#declined" do
    let(:mail) { described_class.with(borrow:).declined }

    it "prévient l'emprunteur sans dévoiler l'adresse du propriétaire" do
      expect(mail.to).to eq([ "bruno@example.com" ])
      expect(mail.reply_to).to be_blank
      expect(mail.body.encoded).not_to include("olga@example.com")
    end
  end

  describe "#cancelled" do
    it "prévient le propriétaire quand l'emprunteur annule" do
      mail = described_class.with(borrow:, cancelled_by: borrower).cancelled
      expect(mail.to).to eq([ "olga@example.com" ])
      expect(text_of(mail)).to include("Bruno Durand a annulé sa demande")
    end

    it "prévient l'emprunteur quand le propriétaire annule" do
      mail = described_class.with(borrow:, cancelled_by: lender).cancelled
      expect(mail.to).to eq([ "bruno@example.com" ])
      expect(text_of(mail)).to include("Olga Petit a annulé le prêt")
    end
  end

  describe "#return_reminder" do
    let(:mail) { described_class.with(borrow:).return_reminder }

    it "rappelle la date de retour à l'emprunteur" do
      expect(mail.to).to eq([ "bruno@example.com" ])
      expect(mail.reply_to).to eq([ "olga@example.com" ])
      expect(text_of(mail)).to include("est à rendre le 15 mars 2027")
    end
  end
end
