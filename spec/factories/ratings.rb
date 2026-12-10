FactoryBot.define do
  factory :rating do
    user
    book_copy
    score { 4 }
  end
end
