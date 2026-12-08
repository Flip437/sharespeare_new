FactoryBot.define do
  factory :user do
    sequence(:email_address) { |n| "lecteur#{n}@example.com" }
    password { "motdepasse123" }
    first_name { "Camille" }
    last_name { "Martin" }
    city { "Lyon" }
    zip_code { "69001" }
  end
end
