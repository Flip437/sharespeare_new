module My
  class BookCopiesController < ApplicationController
    before_action :set_book_copy, only: %i[edit update destroy]
    rate_limit to: 20, within: 1.minute, only: :lookup,
               with: -> { redirect_to new_my_book_copy_path, alert: t("my.book_copies.lookup.rate_limited") }

    def index
      @pagy, @book_copies = pagy(Current.user.book_copies.includes(borrows: :borrower).with_attached_cover.order(:title))
    end

    def new
      @book_copy = Current.user.book_copies.new
    end

    # Pré-remplit le formulaire d'ajout à partir de l'ISBN (Google Books, puis Open Library).
    def lookup
      @isbn = params[:isbn].to_s.strip
      result = BookLookup.find(@isbn)
      if result
        @book_copy = Current.user.book_copies.new(result.to_book_copy_attributes)
        flash.now[:notice] = t(".found", source: result.source)
        if Current.user.book_copies.exists?(isbn: result.isbn)
          flash.now[:alert] = t(".already_owned")
        end
      else
        @book_copy = Current.user.book_copies.new(isbn: @isbn)
        flash.now[:alert] = t(".not_found")
      end
      render :new
    rescue BookLookup::Unavailable
      @book_copy = Current.user.book_copies.new(isbn: @isbn)
      flash.now[:alert] = t(".unavailable")
      render :new
    end

    def create
      @book_copy = Current.user.book_copies.new(book_copy_params)
      if @book_copy.save
        NotifyFollowersJob.perform_later(@book_copy)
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
