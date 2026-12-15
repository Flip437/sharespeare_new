# Page publique d'un lecteur : sa présentation et les livres qu'il partage.
class ReadersController < ApplicationController
  def show
    @reader = User.find(params[:id])
    @pagy, @book_copies = pagy(@reader.book_copies.listed.with_attached_cover.order(created_at: :desc))
    @lendings_count = @reader.lendings.where(status: %w[accepted finished]).count
  end
end
