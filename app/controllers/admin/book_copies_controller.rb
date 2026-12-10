module Admin
  class BookCopiesController < BaseController
    def index
      @q = params[:q].to_s.strip
      @status = params[:status].presence_in(BookCopy.statuses.keys)
      @book_copies = BookCopy.includes(:owner).order(created_at: :desc)
      @book_copies = @book_copies.where(status: @status) if @status
      if @q.present?
        pattern = "%#{BookCopy.sanitize_sql_like(@q)}%"
        @book_copies = @book_copies.where("title ILIKE :p OR author ILIKE :p OR isbn ILIKE :p", p: pattern)
      end
      @pagy, @book_copies = pagy(@book_copies, limit: 50)
    end

    # Modération : retirer un livre du catalogue (impossible tant qu'il est prêté).
    def destroy
      book_copy = BookCopy.find(params[:id])
      if book_copy.destroy
        redirect_to admin_book_copies_path, notice: t(".success", title: book_copy.title), status: :see_other
      else
        redirect_to admin_book_copies_path, alert: book_copy.errors.full_messages.to_sentence, status: :see_other
      end
    end
  end
end
