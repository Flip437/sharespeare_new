# Demandes d'emprunt.
#
# Droits :
# - l'emprunteur crée la demande et peut l'annuler tant qu'elle est en attente ;
# - le propriétaire accepte ou refuse, marque le livre comme rendu,
#   ou annule un prêt accepté qui n'a finalement pas eu lieu.
class BorrowsController < ApplicationController
  TABS = %w[sent received].freeze

  def index
    @tab = TABS.include?(params[:tab]) ? params[:tab] : "sent"
    scope =
      if @tab == "received"
        Current.user.lendings.includes(:borrower, :book_copy)
      else
        Current.user.borrows.includes(book_copy: :owner)
      end.order(Arel.sql("CASE borrows.status WHEN 'pending' THEN 0 WHEN 'accepted' THEN 1 ELSE 2 END"), created_at: :desc)
    @pagy, @borrows = pagy(scope)
  end

  def create
    @book_copy = BookCopy.listed.find(params[:book_id])
    @borrow = @book_copy.borrows.new(borrow_params.merge(borrower: Current.user))
    if @borrow.save
      BorrowMailer.with(borrow: @borrow).request_received.deliver_later
      redirect_to borrows_path(tab: :sent), notice: t(".success", title: @book_copy.title)
    else
      @my_active_borrow = nil
      render "books/show", status: :unprocessable_entity
    end
  end

  def accept  = transition(Current.user.lendings, :accept!, tab: :received)
  def decline = transition(Current.user.lendings, :decline!, tab: :received)
  def finish  = transition(Current.user.lendings, :finish!, tab: :received)

  def cancel
    borrow = Borrow.find(params[:id])
    if borrow.borrower == Current.user && borrow.pending?
      transition(Current.user.borrows, :cancel!, tab: :sent)
    elsif borrow.lender == Current.user && borrow.accepted?
      transition(Current.user.lendings, :cancel!, tab: :received)
    else
      raise ActiveRecord::RecordNotFound
    end
  end

  private

  # E-mail envoyé après chaque transition (aucun quand le livre est rendu).
  NOTIFICATIONS = { accept!: :accepted, decline!: :declined, cancel!: :cancelled }.freeze

  def transition(scope, event, tab:)
    borrow = scope.find(params[:id])
    borrow.public_send(event)
    notify(borrow, event)
    redirect_to borrows_path(tab:), notice: t("borrows.transitions.#{event.to_s.delete('!')}", title: borrow.book_copy.title),
                                    status: :see_other
  rescue ActiveRecord::RecordInvalid => e
    redirect_to borrows_path(tab:), alert: e.record.errors.full_messages.to_sentence, status: :see_other
  end

  def notify(borrow, event)
    email = NOTIFICATIONS[event] or return

    BorrowMailer.with(borrow:, cancelled_by: Current.user).public_send(email).deliver_later
  end

  def borrow_params
    params.expect(borrow: %i[start_date end_date message])
  end
end
