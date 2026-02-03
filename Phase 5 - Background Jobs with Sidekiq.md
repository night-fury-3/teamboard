# Phase 5 - Background Jobs with Sidekiq

This document explains the Phase 5 changes **line by line**.
Each file shows the key lines added or modified and what each line does.

> Feature summary: Adds Sidekiq, configures ActiveJob to use it, and
> introduces background jobs and mailers for welcome and task assignment
> emails.

---

## `Gemfile`

```ruby
gem "sidekiq"
```
- Adds Sidekiq as the background job processor.

---

## `Gemfile.lock`

```ruby
sidekiq (8.1.0)
  connection_pool (>= 2.5.0)
  logger (>= 1.6.0)
  rack (>= 3.0.0)
  redis-client (>= 0.24.0)
```
- Locks Sidekiq and its runtime dependencies.

```ruby
redis-client (0.26.4)
```
- Adds the Redis client dependency for Sidekiq.

---

## `config/application.rb`

```ruby
config.active_job.queue_adapter = :sidekiq
```
- Tells Rails to use Sidekiq for ActiveJob.

---

## `config/initializers/sidekiq.rb`

```ruby
Sidekiq.configure_server do |config|
  config.redis = { url: ENV.fetch("REDIS_URL", "redis://localhost:6379/0") }
end
```
- Configures Sidekiq server to use Redis (defaulting to localhost).

```ruby
Sidekiq.configure_client do |config|
  config.redis = { url: ENV.fetch("REDIS_URL", "redis://localhost:6379/0") }
end
```
- Configures Sidekiq client with the same Redis connection.

---

## `config/routes.rb`

```ruby
authenticate :user, ->(user) { user.admin? } do
  require "sidekiq/web"
  mount Sidekiq::Web => "/sidekiq"
end
```
- Restricts the Sidekiq Web UI to admin users.
- Mounts the dashboard at `/sidekiq`.

---

## `app/jobs/welcome_email_job.rb`

```ruby
class WelcomeEmailJob < ApplicationJob
  queue_as :mailers
```
- Defines the job class and assigns it to the `mailers` queue.

```ruby
  def perform(user_id)
    user = User.find_by(id: user_id)
    return unless user

    UserMailer.with(user: user).welcome_email.deliver_now
  end
end
```
- Loads the user safely.
- Sends the welcome email immediately inside the job.

---

## `app/jobs/task_assignment_notification_job.rb`

```ruby
class TaskAssignmentNotificationJob < ApplicationJob
  queue_as :mailers
```
- Defines the job and queue.

```ruby
  def perform(task_id)
    task = Task.includes(:user).find_by(id: task_id)
    return unless task

    TaskMailer.with(task: task).assignment_email.deliver_now
  end
end
```
- Loads the task and associated user.
- Sends the assignment email.

---

## `app/mailers/user_mailer.rb`

```ruby
class UserMailer < ApplicationMailer
  def welcome_email
    @user = params[:user]
    mail(to: @user.email, subject: "Welcome to TeamBoard")
  end
end
```
- Defines a welcome email that uses a parameterized user.
- Sends to the user's email address.

---

## `app/mailers/task_mailer.rb`

```ruby
class TaskMailer < ApplicationMailer
  def assignment_email
    @task = params[:task]
    @user = @task.user
    mail(to: @user.email, subject: "New task assigned: #{@task.title}")
  end
end
```
- Defines a task assignment email.
- Builds the subject line from the task title.

---

## `app/views/user_mailer/welcome_email.text.erb`

```erb
Welcome to TeamBoard, <%= @user.email %>!

You can now sign in and start creating projects and tasks.
```
- Provides a plain-text welcome email body.

---

## `app/views/task_mailer/assignment_email.text.erb`

```erb
Hi <%= @user.email %>,

You have been assigned a new task: "<%= @task.title %>".
Project: <%= @task.project.name %>
```
- Provides a plain-text task assignment email body.

---

## `app/models/user.rb`

```ruby
after_commit :enqueue_welcome_email, on: :create
```
- Enqueues the welcome email job after the user is created.

```ruby
def enqueue_welcome_email
  WelcomeEmailJob.perform_later(id)
end
```
- Schedules the job asynchronously.

---

## `app/controllers/tasks_controller.rb`

```ruby
if @task.save
  TaskAssignmentNotificationJob.perform_later(@task.id)
  redirect_to @task, notice: "Task created"
```
- Enqueues the task assignment notification after create.
- Keeps the controller response fast while the email sends in background.

