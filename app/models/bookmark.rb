# Un livre mis de côté par un lecteur, pour le retrouver plus tard.
class Bookmark < ApplicationRecord
  belongs_to :user
  belongs_to :book_copy

  validates :book_copy_id, uniqueness: { scope: :user_id }
end
