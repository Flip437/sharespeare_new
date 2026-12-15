# Catalogue : les livres des autres lecteurs, et la fiche d'un livre.
class BooksController < ApplicationController
  def index
    @filters = params.permit(:q, :category, :zip_code, :available, :following).to_h.symbolize_keys.compact_blank
    scope = BookCopy.search(**@filters.except(:following)).where.not(owner: Current.user)
                    .includes(:owner).with_attached_cover.order(created_at: :desc)
    scope = scope.where(owner: Current.user.followed_readers) if @filters[:following] == "1"
    @pagy, @book_copies = pagy(scope)
    @available_count = BookCopy.listed.available.where.not(owner: Current.user).count
    @pending_requests = Current.user.lendings.pending.includes(:borrower, :book_copy).order(:created_at).limit(3)
    @ongoing_borrows = ongoing_borrows.first(3)
  end

  def show
    @book_copy = BookCopy.listed.includes(:owner).find(params[:id])
    @borrow = @book_copy.borrows.new(start_date: Date.current, end_date: 3.weeks.from_now.to_date)
    @my_active_borrow = @book_copy.borrows.active.find_by(borrower: Current.user)
  end

  private

  # Emprunts en cours, dans les deux sens, du plus proche retour au plus lointain.
  def ongoing_borrows
    (Current.user.borrows.accepted.includes(book_copy: :owner) +
      Current.user.lendings.accepted.includes(:borrower, book_copy: :owner)).sort_by(&:end_date)
  end
end
