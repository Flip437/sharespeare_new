class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy

  has_many :book_copies, foreign_key: :owner_id, inverse_of: :owner, dependent: :destroy
  # Demandes que j'ai faites pour emprunter les livres des autres
  has_many :borrows, foreign_key: :borrower_id, inverse_of: :borrower, dependent: :destroy
  # Demandes reçues sur mes livres
  has_many :lendings, through: :book_copies, source: :borrows

  has_many :bookmarks, dependent: :destroy
  has_many :bookmarked_books, through: :bookmarks, source: :book_copy
  has_many :ratings, dependent: :destroy

  # Lecteurs que je suis, et lecteurs qui me suivent
  has_many :follows_given, class_name: "Follow", foreign_key: :follower_id, inverse_of: :follower, dependent: :destroy
  has_many :followed_readers, through: :follows_given, source: :followed
  has_many :follows_received, class_name: "Follow", foreign_key: :followed_id, inverse_of: :followed, dependent: :destroy
  has_many :followers, through: :follows_received, source: :follower

  AVATAR_TYPES = %w[image/jpeg image/png image/webp].freeze
  AVATAR_MAX_SIZE = 5.megabytes

  has_one_attached :avatar do |attachable|
    attachable.variant :thumb, resize_to_fill: [ 96, 96 ], format: :webp
    attachable.variant :large, resize_to_fill: [ 320, 320 ], format: :webp
  end

  # Case « supprimer ma photo » du formulaire de profil.
  attribute :remove_avatar, :boolean
  after_save { avatar.purge_later if remove_avatar && avatar.attached? }

  normalizes :email_address, with: ->(e) { e.strip.downcase }
  normalizes :first_name, :last_name, :city, with: ->(v) { v.strip }
  normalizes :zip_code, with: ->(v) { v.gsub(/\s/, "") }

  validates :email_address, presence: true, uniqueness: true,
                            format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :first_name, :last_name, presence: true
  validates :password, length: { minimum: 8 }, allow_nil: true
  validates :zip_code, format: { with: /\A\d{5}\z/ }, allow_blank: true
  validates :description, length: { maximum: 1000 }
  validate :avatar_is_a_reasonable_image, if: -> { attachment_changes["avatar"] }

  def full_name
    "#{first_name} #{last_name}"
  end

  def following?(user) = follows_given.exists?(followed: user)
  def bookmarked?(book_copy) = bookmarks.exists?(book_copy:)
  def rating_for(book_copy) = ratings.find_by(book_copy:)

  # Un compte ne peut pas être supprimé tant qu'un livre est prêté, dans un sens ou dans l'autre.
  def ongoing_loans? = borrows.accepted.exists? || lendings.accepted.exists?

  # Supprime le compte et tout ce qui en dépend (livres, demandes, abonnements, notes, photo).
  def destroy_account!
    raise ActiveRecord::RecordNotDestroyed.new(I18n.t("activerecord.errors.models.user.ongoing_loans"), self) if ongoing_loans?

    transaction { destroy! }
  end

  def initials = "#{first_name.first}#{last_name.first}".upcase

  private

  def avatar_is_a_reasonable_image
    errors.add(:avatar, :invalid_type) unless avatar.content_type.in?(AVATAR_TYPES)
    errors.add(:avatar, :too_big, max: AVATAR_MAX_SIZE / 1.megabyte) if avatar.byte_size > AVATAR_MAX_SIZE
  end
end
