FactoryBot.define do
  factory :task do
    title { Faker::Lorem.sentence(word_count: 3) }
    status { "open" }
    due_date { 3.days.from_now.to_date }
    association :project
    association :user
  end
end
