require "rails_helper"

RSpec.describe BorrowReturnReminderJob do
  include ActiveJob::TestHelper

  let(:due_tomorrow) { create(:borrow, end_date: Date.current + 1).tap(&:accept!) }

  it "envoie un rappel pour les prêts à rendre demain, une seule fois" do
    due_tomorrow
    later = create(:borrow, end_date: Date.current + 5).tap(&:accept!)
    pending = create(:borrow, end_date: Date.current + 1)

    expect { described_class.perform_now }
      .to have_enqueued_mail(BorrowMailer, :return_reminder).with(params: { borrow: due_tomorrow }, args: []).once
    expect(due_tomorrow.reload.return_reminder_sent_at).to be_present
    expect(later.reload.return_reminder_sent_at).to be_nil
    expect(pending.reload.return_reminder_sent_at).to be_nil

    expect { described_class.perform_now }.not_to have_enqueued_mail(BorrowMailer, :return_reminder)
  end
end
