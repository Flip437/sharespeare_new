# Page publique d'un lecteur : sa présentation et les livres qu'il partage.
class ReadersController < ApplicationController
  def show
    @reader = User.find(params[:id])
    @book_copies = @reader.book_copies.listed.order(created_at: :desc)
    @lendings_count = @reader.lendings.where(status: %w[accepted finished]).count
  end
end
