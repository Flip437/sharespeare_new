# Aperçus : http://localhost:3001/rails/mailers/borrow_mailer
class BorrowMailerPreview < ActionMailer::Preview
  def request_received = BorrowMailer.with(borrow:).request_received
  def accepted         = BorrowMailer.with(borrow:).accepted
  def declined         = BorrowMailer.with(borrow:).declined
  def cancelled        = BorrowMailer.with(borrow:, cancelled_by: borrow.borrower).cancelled
  def return_reminder  = BorrowMailer.with(borrow:).return_reminder

  private

  def borrow = Borrow.where.not(message: [ nil, "" ]).first || Borrow.first!
end
