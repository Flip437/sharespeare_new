# Catalogue : les livres des autres lecteurs, et la fiche d'un livre.
class BooksController < ApplicationController
  PER_PAGE = 48

  def index
    @filters = params.permit(:q, :category, :zip_code, :available).to_h.symbolize_keys
    @book_copies = BookCopy.search(**@filters).where.not(owner: Current.user)
                           .includes(:owner).order(created_at: :desc).limit(PER_PAGE)
  end

  def show
    @book_copy = BookCopy.listed.includes(:owner).find(params[:id])
    @borrow = @book_copy.borrows.new(start_date: Date.current, end_date: 3.weeks.from_now.to_date)
    @my_active_borrow = @book_copy.borrows.active.find_by(borrower: Current.user)
  end
end
