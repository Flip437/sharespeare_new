FactoryBot.define do
  factory :borrow do
    book_copy
    borrower factory: :user
    start_date { Date.current }
    end_date { 2.weeks.from_now.to_date }
    message { "Bonjour, je peux t'emprunter ce livre ?" }
  end
end
