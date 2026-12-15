# Un exemplaire physique d'un livre, possédé par un utilisateur et prêtable.
class BookCopy < ApplicationRecord
  belongs_to :owner, class_name: "User", inverse_of: :book_copies
  has_many :borrows, dependent: :destroy
  has_many :bookmarks, dependent: :destroy
  has_many :ratings, dependent: :destroy

  # Copie locale de cover_url (voir CacheCoverJob) : c'est elle qu'on affiche.
  has_one_attached :cover
  after_commit :cache_cover_later, on: %i[create update], if: :saved_change_to_cover_url?

  enum :status, {
    available: "available",           # disponible au prêt
    lent: "lent",                     # actuellement prêté (un emprunt accepté en cours)
    available_soon: "available_soon", # mis de côté par le propriétaire
    lost: "lost"
  }, validate: true

  CATEGORIES = [
    "Roman", "Policier & thriller", "Science-fiction & fantasy", "BD & manga",
    "Jeunesse", "Essai", "Biographie", "Histoire", "Sciences", "Poésie & théâtre",
    "Développement personnel", "Cuisine", "Voyage", "Art", "Autre"
  ].freeze

  # Statuts que le propriétaire peut choisir lui-même ; « prêté » ne vient que des emprunts.
  OWNER_STATUSES = %w[available available_soon lost].freeze

  scope :listed, -> { where.not(status: :lost) }

  validates :title, presence: true, length: { maximum: 255 }
  validates :author, presence: true, length: { maximum: 255 }
  validates :description, length: { maximum: 1000 }
  validates :isbn, format: { with: /\A(\d{9}[\dX]|\d{13})\z/, message: :invalid_isbn }, allow_blank: true

  validates :category, inclusion: { in: CATEGORIES }, allow_blank: true
  validate :status_consistent_with_borrows, if: :will_save_change_to_status?

  normalizes :isbn, with: ->(isbn) { isbn.gsub(/[\s.-]/, "").upcase }

  before_destroy :ensure_not_lent

  # Recherche du catalogue. Tous les filtres sont optionnels.
  def self.search(q: nil, category: nil, zip_code: nil, available: nil)
    scope = listed
    if q.present?
      pattern = "%#{sanitize_sql_like(q.strip)}%"
      scope = scope.where("book_copies.title ILIKE :p OR book_copies.author ILIKE :p", p: pattern)
    end
    scope = scope.where(category:) if category.present?
    scope = scope.joins(:owner).where(users: { zip_code: zip_code.gsub(/\s/, "") }) if zip_code.present?
    scope = scope.available if available.present? && available != "0"
    scope
  end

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

  # Recalcule la moyenne et le nombre de notes (appelé après chaque note).
  def refresh_ratings!
    update_columns(ratings_count: ratings.count, ratings_average: ratings.average(:score)&.round(2))
  end

  private

  def cache_cover_later
    CacheCoverJob.perform_later(self)
  end

  def status_consistent_with_borrows
    return if new_record? && available?

    accepted = persisted? && borrows.accepted.exists?
    errors.add(:status, :lent_by_borrow) if accepted && !lent?
    errors.add(:status, :lent_without_borrow) if lent? && !accepted
  end

  def ensure_not_lent
    return unless lent? || borrows.accepted.exists?

    errors.add(:base, :lent_cannot_be_destroyed)
    throw :abort
  end
end
