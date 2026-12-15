# Page d'accueil publique : présente Sharespeare aux visiteurs.
class HomeController < ApplicationController
  allow_unauthenticated_access

  def show
    return redirect_to books_path if authenticated?

    @covers = BookCopy.listed.joins(:cover_attachment).with_attached_cover.order(created_at: :desc).limit(20).map(&:cover).uniq { it.blob.checksum }.first(5)
    @stats = {
      books: BookCopy.listed.count,
      readers: User.count,
      lendings: Borrow.where(status: %w[accepted finished]).count
    }
  end
end
