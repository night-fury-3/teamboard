FactoryBot.define do
  factory :comment do
    body { Faker::Lorem.sentence(word_count: 8) }
    association :task
    association :user
  end
end
