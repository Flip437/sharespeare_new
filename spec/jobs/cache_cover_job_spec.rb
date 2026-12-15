require "rails_helper"

RSpec.describe CacheCoverJob do
  include ActiveJob::TestHelper

  let(:url) { "https://covers.example.org/1.jpg" }

  before do
    allow(Resolv).to receive(:getaddresses).and_return([ "93.184.216.34" ])
    stub_request(:get, url).to_return(body: file_fixture("cover.jpg").binread)
  end

  it "copie la couverture quand un livre est ajouté avec une adresse de couverture" do
    book = perform_enqueued_jobs(only: described_class) { create(:book_copy, cover_url: url) }
    expect(book.reload.cover).to be_attached
    expect(book.cover.content_type).to eq("image/jpeg")
  end

  it "retire la copie quand l'adresse est effacée" do
    book = perform_enqueued_jobs(only: described_class) { create(:book_copy, cover_url: url) }
    perform_enqueued_jobs(only: described_class) { book.update!(cover_url: "") }
    expect(book.reload.cover).not_to be_attached
  end

  it "n'affiche rien plutôt qu'une image distante si le téléchargement échoue" do
    stub_request(:get, url).to_return(status: 404)
    book = perform_enqueued_jobs(only: described_class) { create(:book_copy, cover_url: url) }
    expect(book.reload.cover).not_to be_attached
  end
end
