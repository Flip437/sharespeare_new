# Un exemplaire physique d'un livre, possédé par un utilisateur et prêtable.
class BookCopy < ApplicationRecord
  belongs_to :owner, class_name: "User", inverse_of: :book_copies
  has_many :borrows, dependent: :destroy

  enum :status, {
    available: "available",           # disponible au prêt
    lent: "lent",                     # actuellement prêté (un emprunt accepté en cours)
    available_soon: "available_soon", # mis de côté par le propriétaire
    lost: "lost"
  }, validate: true

  validates :title, presence: true, length: { maximum: 255 }
  validates :author, presence: true, length: { maximum: 255 }
  validates :description, length: { maximum: 1000 }
  validates :isbn, format: { with: /\A(\d{9}[\dX]|\d{13})\z/, message: :invalid_isbn }, allow_blank: true

  normalizes :isbn, with: ->(isbn) { isbn.gsub(/[\s.-]/, "").upcase }

  before_destroy :ensure_not_lent

  def current_borrow
    borrows.accepted.first
  end

  def borrowable_by?(user)
    available? && owner != user
  end

  # Remet le statut en cohérence avec les emprunts : prêté s'il existe un
  # emprunt accepté, disponible sinon. Les statuts choisis par le propriétaire
  # (available_soon, lost) ne sont pas écrasés quand aucun emprunt n'est en cours.
  def sync_status_with_borrows!
    if borrows.accepted.exists?
      update!(status: :lent)
    elsif lent?
      update!(status: :available)
    end
  end

  private

  def ensure_not_lent
    return unless lent? || borrows.accepted.exists?

    errors.add(:base, :lent_cannot_be_destroyed)
    throw :abort
  end
end
