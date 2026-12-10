# Note d'un lecteur sur un livre, de 1 à 5.
class Rating < ApplicationRecord
  SCORES = (1..5)

  belongs_to :user
  belongs_to :book_copy

  validates :score, inclusion: { in: SCORES }
  validates :book_copy_id, uniqueness: { scope: :user_id }

  after_commit :refresh_book_copy_average

  private

  def refresh_book_copy_average
    book_copy.refresh_ratings! unless book_copy.destroyed?
  end
end
