module Admin
  class BorrowsController < BaseController
    def index
      @status = params[:status].presence_in(Borrow.statuses.keys + [ "overdue" ])
      @borrows = Borrow.includes(:borrower, book_copy: :owner).order(updated_at: :desc)
      @borrows =
        case @status
        when "overdue" then @borrows.accepted.where(end_date: ...Date.current)
        when nil then @borrows
        else @borrows.where(status: @status)
        end
      @pagy, @borrows = pagy(@borrows, limit: 50)
    end
  end
end
