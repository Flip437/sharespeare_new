class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy

  has_many :book_copies, foreign_key: :owner_id, inverse_of: :owner, dependent: :restrict_with_error
  # Demandes que j'ai faites pour emprunter les livres des autres
  has_many :borrows, foreign_key: :borrower_id, inverse_of: :borrower, dependent: :restrict_with_error
  # Demandes reçues sur mes livres
  has_many :lendings, through: :book_copies, source: :borrows

  normalizes :email_address, with: ->(e) { e.strip.downcase }
  normalizes :first_name, :last_name, :city, with: ->(v) { v.strip }
  normalizes :zip_code, with: ->(v) { v.gsub(/\s/, "") }

  validates :email_address, presence: true, uniqueness: true,
                            format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :first_name, :last_name, presence: true
  validates :password, length: { minimum: 8 }, allow_nil: true
  validates :zip_code, format: { with: /\A\d{5}\z/ }, allow_blank: true
  validates :description, length: { maximum: 1000 }

  def full_name
    "#{first_name} #{last_name}"
  end
end
