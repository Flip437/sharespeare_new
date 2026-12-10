require "rails_helper"

RSpec.describe "Suivre un lecteur", type: :request do
  include ActiveJob::TestHelper

  let(:olga) { create(:user, first_name: "Olga") }
  let(:bruno) { create(:user, first_name: "Bruno") }

  before { sign_in(olga) }

  it "suit puis ne suit plus un lecteur" do
    expect { post reader_follow_path(bruno) }.to change { olga.followed_readers.count }.by(1)
    expect(response).to redirect_to(reader_path(bruno))
    post reader_follow_path(bruno)
    expect(olga.followed_readers.count).to eq(1)

    get reader_path(bruno)
    expect(response.body).to include("Ne plus suivre")

    expect { delete reader_follow_path(bruno) }.to change { olga.followed_readers.count }.by(-1)
  end

  it "ne permet pas de se suivre soi-même" do
    expect { post reader_follow_path(olga) }.not_to change(Follow, :count)
    expect(flash[:alert]).to include("ne peut pas être vous-même")
  end

  it "prévient les abonnés quand le lecteur ajoute un livre" do
    olga.follows_given.create!(followed: bruno)
    sign_in(bruno)

    expect do
      perform_enqueued_jobs(only: NotifyFollowersJob) do
        post my_book_copies_path, params: { book_copy: { title: "Germinal", author: "Émile Zola" } }
      end
    end.to have_enqueued_mail(FollowerMailer, :new_book).with(params: hash_including(follower: olga), args: []).once
  end

  it "filtre le catalogue sur les lecteurs suivis" do
    create(:book_copy, owner: bruno, title: "Germinal")
    create(:book_copy, title: "Nana")
    olga.follows_given.create!(followed: bruno)

    get books_path(following: "1")
    expect(response.body).to include("Germinal")
    expect(response.body).not_to include("Nana")
  end
end

RSpec.describe FollowerMailer do
  it "annonce le nouveau livre avec un lien pour se désabonner" do
    owner = create(:user, first_name: "Bruno", last_name: "Durand")
    follower = create(:user, first_name: "Olga", email_address: "olga@example.com")
    book = create(:book_copy, owner:, title: "Germinal", author: "Émile Zola")

    mail = described_class.with(book_copy: book, follower:).new_book
    expect(mail.to).to eq([ "olga@example.com" ])
    expect(mail.subject).to eq("Bruno a ajouté « Germinal » à sa bibliothèque")
    expect(mail.text_part.decoded).to include("Bruno Durand, que vous suivez", "/books/#{book.id}", "/readers/#{owner.id}")
  end
end
