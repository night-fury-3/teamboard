FactoryBot.define do
  factory :project do
    name { Faker::Company.name }
    description { Faker::Lorem.paragraph(sentence_count: 2) }
    association :user
  end
end
