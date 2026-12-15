# Livres mis de côté (« favoris »).
class BookmarksController < ApplicationController
  before_action :set_book_copy, only: %i[create destroy]

  def index
    @pagy, @book_copies = pagy(Current.user.bookmarked_books.listed.includes(:owner).with_attached_cover.order("bookmarks.created_at DESC"))
  end

  def create
    Current.user.bookmarks.find_or_create_by!(book_copy: @book_copy)
    redirect_back_or_to book_path(@book_copy), notice: t(".success", title: @book_copy.title), status: :see_other
  end

  def destroy
    Current.user.bookmarks.where(book_copy: @book_copy).destroy_all
    redirect_back_or_to book_path(@book_copy), notice: t(".success", title: @book_copy.title), status: :see_other
  end

  private

  def set_book_copy
    @book_copy = BookCopy.listed.find(params[:book_id])
  end
end
