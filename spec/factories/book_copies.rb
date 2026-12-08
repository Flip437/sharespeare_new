FactoryBot.define do
  factory :book_copy do
    owner factory: :user
    title { "Le Comte de Monte-Cristo" }
    author { "Alexandre Dumas" }
    category { "Roman" }
  end
end
