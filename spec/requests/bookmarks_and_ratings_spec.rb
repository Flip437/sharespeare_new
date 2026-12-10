require "rails_helper"

RSpec.describe "Mettre de côté", type: :request do
  let(:user) { create(:user) }
  let(:book) { create(:book_copy, title: "Germinal") }

  before { sign_in(user) }

  it "met un livre de côté, l'affiche dans la liste, puis le retire" do
    post book_bookmark_path(book)
    expect(user.bookmarked_books).to eq([ book ])
    post book_bookmark_path(book)
    expect(user.bookmarks.count).to eq(1)

    get bookmarks_path
    expect(response.body).to include("Germinal")

    delete book_bookmark_path(book)
    expect(user.bookmarks).to be_empty
  end

  it "n'accepte pas un livre perdu" do
    post book_bookmark_path(create(:book_copy, status: :lost))
    expect(response).to have_http_status(:not_found)
  end
end

RSpec.describe "Noter un livre", type: :request do
  let(:user) { create(:user) }
  let(:book) { create(:book_copy) }

  before { sign_in(user) }

  it "note, change sa note, et met à jour la moyenne" do
    create(:rating, book_copy: book, score: 2)
    post book_rating_path(book, score: 5)
    expect(book.reload).to have_attributes(ratings_count: 2, ratings_average: 3.5)

    post book_rating_path(book, score: 4)
    expect(user.ratings.sole.score).to eq(4)
    expect(book.reload.ratings_average).to eq(3)

    get book_path(book)
    expect(response.body).to include("3,0", "(2 notes)")

    delete book_rating_path(book)
    expect(book.reload).to have_attributes(ratings_count: 1, ratings_average: 2)
  end

  it "refuse une note hors de 1 à 5" do
    post book_rating_path(book, score: 9)
    expect(flash[:alert]).to be_present
    expect(book.reload.ratings_count).to eq(0)
  end
end
