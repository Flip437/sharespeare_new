module My
  class BookCopiesController < ApplicationController
    before_action :set_book_copy, only: %i[edit update destroy]

    def index
      @book_copies = Current.user.book_copies.includes(borrows: :borrower).order(:title)
    end

    def new
      @book_copy = Current.user.book_copies.new
    end

    def create
      @book_copy = Current.user.book_copies.new(book_copy_params)
      if @book_copy.save
        redirect_to my_book_copies_path, notice: t(".success", title: @book_copy.title)
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @book_copy.update(book_copy_params)
        redirect_to my_book_copies_path, notice: t(".success", title: @book_copy.title)
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      if @book_copy.destroy
        redirect_to my_book_copies_path, notice: t(".success", title: @book_copy.title), status: :see_other
      else
        redirect_to my_book_copies_path, alert: @book_copy.errors.full_messages.to_sentence, status: :see_other
      end
    end

    private

    def set_book_copy
      @book_copy = Current.user.book_copies.find(params[:id])
    end

    def book_copy_params
      permitted = params.expect(book_copy: %i[title author description isbn category cover_url status])
      # Le statut « prêté » est piloté par les emprunts, jamais par le formulaire.
      permitted.delete(:status) unless BookCopy::OWNER_STATUSES.include?(permitted[:status])
      permitted.delete(:status) if @book_copy&.lent?
      permitted
    end
  end
end
