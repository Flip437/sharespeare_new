# E-mails envoyés aux deux parties d'un emprunt.
#
#   BorrowMailer.with(borrow:).request_received.deliver_later
#
# Le Reply-To pointe vers l'autre partie : répondre à l'e-mail suffit
# pour s'organiser (lieu et heure de la remise du livre).
class BorrowMailer < ApplicationMailer
  before_action { @borrow = params[:borrow] }
  before_action { @book = @borrow.book_copy }
  before_action { @borrower = @borrow.borrower }
  before_action { @lender = @borrow.lender }

  # Au propriétaire : quelqu'un veut emprunter son livre.
  def request_received
    notify @lender, reply_to: @borrower, name: @borrower.first_name
  end

  # À l'emprunteur : sa demande est acceptée.
  def accepted
    notify @borrower, reply_to: @lender, name: @lender.first_name
  end

  # À l'emprunteur : sa demande est refusée.
  def declined
    notify @borrower, name: @lender.first_name
  end

  # À l'autre partie : la demande ou le prêt est annulé.
  def cancelled
    @canceller = params.fetch(:cancelled_by)
    @recipient = @canceller == @borrower ? @lender : @borrower
    notify @recipient, name: @canceller.first_name
  end

  # À l'emprunteur, la veille de la date de retour.
  def return_reminder
    notify @borrower, reply_to: @lender
  end

  private

  def notify(recipient, reply_to: nil, **subject_vars)
    @recipient = recipient
    mail to: email_address_with_name(recipient.email_address, recipient.full_name),
         reply_to: reply_to && email_address_with_name(reply_to.email_address, reply_to.full_name),
         subject: t(".subject", title: @book.title, **subject_vars)
  end
end
