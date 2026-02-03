# Phase 9 - Testing with RSpec

This document explains the Phase 9 changes **line by line**.
Each file shows the key lines added or modified and what each line does.

> Feature summary: Adds RSpec, FactoryBot, and Faker, plus model, policy,
> request, job, and service specs for the TeamBoard app.

---

## `Gemfile`

```ruby
gem "factory_bot_rails"
gem "faker"
gem "rspec-rails"
```
- Adds RSpec and test data helpers to the development/test group.

---

## `Gemfile.lock`

```ruby
rspec-rails (8.0.2)
```
- Locks the RSpec Rails integration.

```ruby
factory_bot_rails (6.5.1)
```
- Locks FactoryBot for factories.

```ruby
faker (3.6.0)
```
- Locks Faker for seeded test data.

---

## `.rspec`

```text
--require spec_helper
```
- Ensures RSpec loads the spec helper for every run.

---

## `spec/rails_helper.rb`

```ruby
require 'pundit/rspec'
```
- Adds Pundit matchers for policy specs.

```ruby
config.use_transactional_fixtures = true
config.include FactoryBot::Syntax::Methods
```
- Runs tests inside DB transactions and enables FactoryBot shorthand.

```ruby
config.infer_spec_type_from_file_location!
```
- Infers spec types (model, request, etc.) based on file location.

---

## `spec/factories/users.rb`

```ruby
factory :user do
  email { Faker::Internet.unique.email }
  password { "password123" }
  password_confirmation { "password123" }
  role { "member" }
```
- Defines a user factory compatible with Devise.

```ruby
trait :admin do
  role { "admin" }
end
```
- Adds an admin role for authorization testing.

---

## `spec/factories/projects.rb`

```ruby
factory :project do
  name { Faker::Company.name }
  description { Faker::Lorem.paragraph(sentence_count: 2) }
  association :user
end
```
- Defines a project factory owned by a user.

---

## `spec/factories/tasks.rb`

```ruby
factory :task do
  title { Faker::Lorem.sentence(word_count: 3) }
  status { "open" }
  due_date { 3.days.from_now.to_date }
  association :project
  association :user
end
```
- Defines a task factory with default status and associations.

---

## `spec/factories/comments.rb`

```ruby
factory :comment do
  body { Faker::Lorem.sentence(word_count: 8) }
  association :task
  association :user
end
```
- Defines a comment factory tied to a task and user.

---

## `spec/factories/task_audit_logs.rb`

```ruby
factory :task_audit_log do
  action { "close" }
  details { "Task closed for testing" }
  association :task
  association :user
end
```
- Defines an audit log factory for workflow specs.

---

## `spec/models/project_spec.rb`

```ruby
project = build(:project, name: nil)
expect(project).not_to be_valid
```
- Verifies that a project name is required.

```ruby
project = create(:project, name: "Team Board")
expect(project.slug).to eq("team-board")
```
- Confirms slug generation on create.

---

## `spec/models/task_spec.rb`

```ruby
task = build(:task, status: "invalid")
expect(task).not_to be_valid
```
- Ensures invalid statuses are rejected.

```ruby
overdue = create(:task, due_date: 2.days.ago.to_date, status: "open")
expect(Task.overdue).to include(overdue)
```
- Tests the overdue scope behavior.

---

## `spec/policies/project_policy_spec.rb`

```ruby
expect(policy.new(admin, project)).to permit_actions(%i[show update destroy])
```
- Verifies admins can manage any project.

```ruby
expect(policy.new(owner, project)).to permit_actions(%i[show update destroy])
```
- Verifies owners can manage their own projects.

```ruby
expect(policy.new(other, project)).to forbid_actions(%i[show update destroy])
```
- Verifies other users are denied.

---

## `spec/requests/api/v1/projects_spec.rb`

```ruby
get "/api/v1/projects", headers: headers
expect(response).to have_http_status(:ok)
```
- Confirms the projects index endpoint works with auth.

```ruby
get "/api/v1/projects"
expect(response).to have_http_status(:unauthorized)
```
- Confirms missing tokens are rejected.

---

## `spec/requests/api/v1/tasks_spec.rb`

```ruby
post "/api/v1/projects/#{project.id}/tasks",
     params: { task: { title: "API Task", status: "open" } },
     headers: headers
```
- Exercises task creation through the API.

---

## `spec/jobs/welcome_email_job_spec.rb`

```ruby
ActionMailer::Base.deliveries.clear
```
- Resets email deliveries before the test.

```ruby
expect { described_class.perform_now(user.id) }
  .to change { ActionMailer::Base.deliveries.count }.by(1)
```
- Verifies the welcome email is sent.

---

## `spec/services/create_project_with_default_tasks_spec.rb`

```ruby
result = described_class.call(
  user: user,
  params: { name: "Service Project", description: "Created in a service" }
)
```
- Calls the service with a user and params.

```ruby
expect(result.success?).to be(true)
expect(result.value.tasks.count).to eq(3)
```
- Confirms the service returns success and seeds default tasks.

