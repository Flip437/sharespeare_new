# Un lecteur en suit un autre pour être prévenu de ses nouveaux livres.
class Follow < ApplicationRecord
  belongs_to :follower, class_name: "User"
  belongs_to :followed, class_name: "User"

  validates :followed_id, uniqueness: { scope: :follower_id }
  validate :not_self

  private

  def not_self
    errors.add(:followed, :self) if follower_id == followed_id
  end
end
