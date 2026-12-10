class AddReturnReminderSentAtToBorrows < ActiveRecord::Migration[8.1]
  def change
    add_column :borrows, :return_reminder_sent_at, :datetime
  end
end
