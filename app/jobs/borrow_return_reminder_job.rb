# Rappelle aux emprunteurs, la veille, qu'un livre est à rendre.
# Lancé chaque matin par Solid Queue (config/recurring.yml).
# return_reminder_sent_at évite un double envoi si le job tourne deux fois.
class BorrowReturnReminderJob < ApplicationJob
  queue_as :default

  def perform(date = Date.current)
    Borrow.accepted.where(end_date: date + 1, return_reminder_sent_at: nil).find_each do |borrow|
      BorrowMailer.with(borrow:).return_reminder.deliver_later
      borrow.update_column(:return_reminder_sent_at, Time.current)
    end
  end
end
