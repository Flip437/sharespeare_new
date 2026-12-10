# Noter un livre de 1 à 5, changer sa note ou la retirer.
class RatingsController < ApplicationController
  before_action { @book_copy = BookCopy.listed.find(params[:book_id]) }

  def create
    rating = Current.user.ratings.find_or_initialize_by(book_copy: @book_copy)
    rating.score = params[:score]
    if rating.save
      redirect_to book_path(@book_copy), notice: t(".success", count: rating.score), status: :see_other
    else
      redirect_to book_path(@book_copy), alert: rating.errors.full_messages.to_sentence, status: :see_other
    end
  end

  def destroy
    Current.user.ratings.where(book_copy: @book_copy).destroy_all
    redirect_to book_path(@book_copy), notice: t(".success"), status: :see_other
  end
end
