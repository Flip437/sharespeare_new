module Admin
  class UsersController < BaseController
    def index
      @q = params[:q].to_s.strip
      @users = User.includes(:book_copies, avatar_attachment: :blob).order(created_at: :desc)
      if @q.present?
        pattern = "%#{User.sanitize_sql_like(@q)}%"
        @users = @users.where("first_name ILIKE :p OR last_name ILIKE :p OR email_address ILIKE :p OR city ILIKE :p", p: pattern)
      end
      @pagy, @users = pagy(@users, limit: 50)
    end

    def show
      @user = User.find(params[:id])
      @book_copies = @user.book_copies.order(created_at: :desc)
      @borrows = @user.borrows.includes(book_copy: :owner).order(created_at: :desc)
    end

    # Donner ou retirer les droits d'administration (jamais les siens, pour ne pas s'enfermer dehors).
    def toggle_admin
      user = User.find(params[:id])
      if user == Current.user
        redirect_to admin_user_path(user), alert: t(".self"), status: :see_other
      else
        user.update!(admin: !user.admin?)
        redirect_to admin_user_path(user), notice: t(user.admin? ? ".granted" : ".revoked", name: user.full_name), status: :see_other
      end
    end
  end
end
