# Une demande d'emprunt d'un exemplaire par un utilisateur.
#
# Cycle de vie :
#   pending  -> accepted | declined | cancelled
#   accepted -> finished | cancelled
#
# Le statut de l'exemplaire suit celui de l'emprunt (voir BookCopy#sync_status_with_borrows!).
class Borrow < ApplicationRecord
  belongs_to :book_copy
  belongs_to :borrower, class_name: "User", inverse_of: :borrows

  enum :status, {
    pending: "pending",
    accepted: "accepted",
    declined: "declined",
    cancelled: "cancelled",
    finished: "finished"
  }, validate: true

  TRANSITIONS = {
    "pending" => %w[accepted declined cancelled],
    "accepted" => %w[finished cancelled]
  }.freeze

  ACTIVE_STATUSES = %w[pending accepted].freeze

  scope :active, -> { where(status: ACTIVE_STATUSES) }

  delegate :owner, to: :book_copy
  alias_method :lender, :owner

  validates :start_date, :end_date, presence: true
  validates :message, length: { maximum: 400 }
  validate :end_date_after_start_date
  validate :start_date_not_in_the_past, on: :create
  validate :borrower_is_not_owner, on: :create
  validate :book_copy_is_available, on: :create
  validate :no_other_active_request, on: :create
  validate :status_transition_allowed, on: :update, if: :will_save_change_to_status?
  validate :book_copy_still_available, on: :update, if: -> { will_save_change_to_status?(to: "accepted") }

  after_save :sync_book_copy_status, if: :saved_change_to_status?

  def accept!  = transition_to!(:accepted)
  def decline! = transition_to!(:declined)
  def cancel!  = transition_to!(:cancelled)
  def finish!  = transition_to!(:finished)

  # Jours restants avant la date de retour (négatif en cas de retard).
  def days_left(today = Date.current) = (end_date - today).to_i

  def overdue?(today = Date.current) = accepted? && today > end_date

  # Part de la durée de l'emprunt déjà écoulée, entre 0 et 1.
  def elapsed_ratio(today = Date.current)
    total = (end_date - start_date).to_i + 1
    ((today - start_date).to_i + 1).fdiv(total).clamp(0.0, 1.0)
  end

  def can_transition_to?(new_status)
    TRANSITIONS.fetch(status, []).include?(new_status.to_s)
  end

  private

  def transition_to!(new_status)
    transaction do
      book_copy.lock!
      update!(status: new_status)
    end
  end

  def sync_book_copy_status
    book_copy.sync_status_with_borrows!
  end

  def end_date_after_start_date
    return if start_date.blank? || end_date.blank?

    errors.add(:end_date, :before_start_date) if end_date < start_date
  end

  def start_date_not_in_the_past
    return if start_date.blank?

    errors.add(:start_date, :in_the_past) if start_date < Date.current
  end

  def borrower_is_not_owner
    errors.add(:borrower, :is_owner) if book_copy && borrower && book_copy.owner == borrower
  end

  def book_copy_is_available
    errors.add(:book_copy, :not_available) if book_copy && !book_copy.available?
  end

  def no_other_active_request
    return unless book_copy && borrower

    if Borrow.active.where(book_copy:, borrower:).exists?
      errors.add(:book_copy, :already_requested)
    end
  end

  def status_transition_allowed
    return if TRANSITIONS.fetch(status_was, []).include?(status)

    errors.add(:status, :invalid_transition, from: status_was, to: status)
  end

  def book_copy_still_available
    errors.add(:book_copy, :not_available) unless book_copy.available?
  end
end
