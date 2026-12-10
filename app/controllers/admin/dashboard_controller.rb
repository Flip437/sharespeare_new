module Admin
  class DashboardController < BaseController
    def show
      @stats = {
        users: User.count,
        new_users: User.where(created_at: 7.days.ago..).count,
        books: BookCopy.listed.count,
        new_books: BookCopy.where(created_at: 7.days.ago..).count,
        active_borrows: Borrow.accepted.count,
        pending_borrows: Borrow.pending.count,
        overdue_borrows: Borrow.accepted.where(end_date: ...Date.current).count
      }
      @latest_users = User.order(created_at: :desc).limit(5)
      @latest_borrows = Borrow.includes(:borrower, book_copy: :owner).order(updated_at: :desc).limit(8)
    end
  end
end
