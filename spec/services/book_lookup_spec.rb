require "rails_helper"

RSpec.describe BookLookup do
  let(:isbn) { "978-2-07-036002-4" }

  it "utilise Google Books en priorité" do
    stub_google_books(body: fixture_json("google_books_letranger.json"))
    open_library = stub_open_library

    result = described_class.find(isbn)

    expect(result).to have_attributes(
      isbn: "9782070360024", title: "L'étranger", author: "Albert Camus", category: "Roman",
      description: "Aujourd'hui, maman est morte. Ou peut-être hier, je ne sais pas.", source: "Google Books"
    )
    expect(result.cover_url).to start_with("https://books.google.com/")
    expect(result.cover_url).not_to include("edge=curl")
    expect(open_library).not_to have_been_requested
  end

  it "se rabat sur Open Library quand Google ne trouve rien" do
    stub_google_books
    stub_open_library(body: fixture_json("open_library_letranger.json"))

    expect(described_class.find(isbn)).to have_attributes(
      title: "L’étranger", author: "Albert Camus", category: "Roman",
      cover_url: "https://covers.openlibrary.org/b/id/123-M.jpg", source: "Open Library"
    )
  end

  it "se rabat sur Open Library quand Google refuse (quota dépassé)" do
    stub_google_books(status: 429)
    stub_open_library(body: fixture_json("open_library_letranger.json"))
    expect(described_class.find(isbn).source).to eq "Open Library"
  end

  it "renvoie nil quand aucun service ne trouve le livre" do
    stub_google_books
    stub_open_library
    expect(described_class.find(isbn)).to be_nil
  end

  it "lève Unavailable quand aucun service ne répond" do
    stub_request(:get, BookLookupStubs::GOOGLE).to_timeout
    stub_open_library(status: 503)
    expect { described_class.find(isbn) }.to raise_error(BookLookup::Unavailable)
  end

  it "n'interroge aucun service pour un ISBN mal formé" do
    expect(described_class.find("1234")).to be_nil
    expect(a_request(:get, /./)).not_to have_been_made
  end

  it "transmet la clé Google Books si elle est configurée" do
    allow(BookLookup::GoogleBooks).to receive(:api_key).and_return("cle-de-test")
    stub = stub_request(:get, BookLookupStubs::GOOGLE).with(query: hash_including(key: "cle-de-test"))
                                                     .to_return(body: { totalItems: 0 }.to_json)
    stub_open_library
    described_class.find(isbn)
    expect(stub).to have_been_requested
  end

  describe ".category_for" do
    it "retient la catégorie la plus représentée" do
      expect(described_class.category_for([ "Fiction", "French fiction", "Novels", "Comics & graphic novels, literary" ])).to eq "Roman"
    end

    it "reconnaît les catégories hiérarchiques de Google" do
      expect(described_class.category_for([ "Comics & Graphic Novels / Manga / General" ])).to eq "BD & manga"
      expect(described_class.category_for([ "Juvenile Fiction / General" ])).to eq "Jeunesse"
    end

    it "renvoie nil sans correspondance" do
      expect(described_class.category_for([ "Zzz" ])).to be_nil
      expect(described_class.category_for(nil)).to be_nil
    end
  end
end

RSpec.describe BookLookup, ".category_for (règles précises d'abord)" do
  it "ne compte pas « Science fiction » comme un roman" do
    labels = [ "Fiction", "Science fiction", "Science Fiction, American", "Fiction, science fiction, general" ]
    expect(described_class.category_for(labels)).to eq "Science-fiction & fantasy"
  end
end

RSpec.describe BookLookup, ".category_for (catégories génériques)" do
  it "préfère un genre précis aux nombreux sujets génériques (cas de Dune)" do
    labels = [ "Fiction", "Fiction, science fiction, general", "Dune (imaginary place), fiction", "Science fiction",
               "Science-fiction", "nyt:trade-fiction-paperback=2021-11-07", "award:hugo_award=novel",
               "award:nebula_award=novel", "American Science fiction", "Fantasy fiction", "Romans, nouvelles" ]
    expect(described_class.category_for(labels)).to eq "Science-fiction & fantasy"
  end

  it "garde « Roman » quand le genre précis est marginal (cas de L'Étranger)" do
    labels = [ "Fiction", "French fiction", "Philosophical Novels", "Fiction, psychological", "Novela francesa",
               "Romans, nouvelles", "Comics & graphic novels, literary", "History" ]
    expect(described_class.category_for(labels)).to eq "Roman"
  end
end
