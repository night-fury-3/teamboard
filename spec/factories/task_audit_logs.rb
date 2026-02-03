FactoryBot.define do
  factory :task_audit_log do
    action { "close" }
    details { "Task closed for testing" }
    association :task
    association :user
  end
end
