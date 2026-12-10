# Page d'accueil publique : présente Sharespeare aux visiteurs.
class HomeController < ApplicationController
  allow_unauthenticated_access

  def show
    return redirect_to books_path if authenticated?

    @covers = BookCopy.listed.where.not(cover_url: [ nil, "" ]).order(created_at: :desc).limit(20).pluck(:cover_url).uniq.first(5)
    @stats = {
      books: BookCopy.listed.count,
      readers: User.count,
      lendings: Borrow.where(status: %w[accepted finished]).count
    }
  end
end
