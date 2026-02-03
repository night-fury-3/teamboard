# Phase 6 - Service Objects & Architecture

This document explains the Phase 6 changes **line by line**.
Each file shows the key lines added or modified and what each line does.

> Feature summary: Introduces service objects for project creation,
> task assignment, and task closing. Removes a "bad callback" and adds
> an audit log model to track workflow actions.

---

## `app/services/service_result.rb`

```ruby
class ServiceResult
  attr_reader :value, :errors
```
- Defines a simple result object with a `value` and `errors` list.

```ruby
  def initialize(success:, value: nil, errors: [])
    @success = success
    @value = value
    @errors = Array(errors)
  end
```
- Stores success flag, return value, and normalizes errors.

```ruby
  def self.success(value = nil)
    new(success: true, value: value)
  end
```
- Convenience constructor for success results.

```ruby
  def self.failure(errors, value: nil)
    new(success: false, value: value, errors: errors)
  end
```
- Convenience constructor for failure results.

```ruby
  def success?
    @success
  end

  def failure?
    !@success
  end
end
```
- Predicate methods for result status.

---

## `app/services/create_project_with_default_tasks.rb`

```ruby
class CreateProjectWithDefaultTasks
  DEFAULT_TASK_TITLES = ["Kickoff", "Requirements", "First delivery"].freeze
```
- Defines the service class and default tasks to seed.

```ruby
  def self.call(user:, params:)
    new(user: user, params: params).call
  end
```
- Exposes a simple `.call` API.

```ruby
  def initialize(user:, params:)
    @user = user
    @params = params
  end
```
- Stores dependencies for later use.

```ruby
  def call
    project = user.projects.new(params)
    return ServiceResult.failure(project.errors.full_messages, value: project) unless project.save
```
- Builds and saves the project, returning a failure result if invalid.

```ruby
    DEFAULT_TASK_TITLES.each do |title|
      task = project.tasks.new(title: title, status: "open", user: user)
      return ServiceResult.failure(task.errors.full_messages, value: project) unless task.save

      task.comments.create!(user: user, body: "Task created via project setup")
    end
```
- Seeds default tasks and adds a system comment for each.

```ruby
    ServiceResult.success(project)
  end
```
- Returns the created project on success.

```ruby
  private

  attr_reader :user, :params
end
```
- Keeps internal dependencies private.

---

## `app/services/assign_task_to_user.rb`

```ruby
class AssignTaskToUser
  def self.call(task:, assignee:, actor:)
    new(task: task, assignee: assignee, actor: actor).call
  end
```
- Provides a `.call` interface for the service.

```ruby
  def initialize(task:, assignee:, actor:)
    @task = task
    @assignee = assignee
    @actor = actor
  end
```
- Stores the task, assignee, and actor for auditing.

```ruby
  def call
    task.user = assignee
    return ServiceResult.failure(task.errors.full_messages, value: task) unless task.save
```
- Assigns the task and saves it, returning errors if invalid.

```ruby
    task.comments.create!(user: actor, body: "Assigned to #{assignee.email}")
    TaskAssignmentNotificationJob.perform_later(task.id)
```
- Adds an audit comment and enqueues a notification job.

```ruby
    ServiceResult.success(task)
  end
```
- Returns the saved task on success.

```ruby
  private

  attr_reader :task, :assignee, :actor
end
```
- Keeps internal dependencies private.

---

## `app/services/close_task_workflow.rb`

```ruby
class CloseTaskWorkflow
  def self.call(task:, actor:)
    new(task: task, actor: actor).call
  end
```
- Provides a `.call` interface for closing tasks.

```ruby
  def initialize(task:, actor:)
    @task = task
    @actor = actor
  end
```
- Stores the task and the user performing the action.

```ruby
  def call
    policy = TaskPolicy.new(actor, task)
    return ServiceResult.failure("Not authorized to close task", value: task) unless policy.update?
```
- Uses the Pundit policy to enforce permissions.

```ruby
    task.status = "done"
    return ServiceResult.failure(task.errors.full_messages, value: task) unless task.save
```
- Updates the task status and handles validation failures.

```ruby
    TaskAuditLog.create!(
      task: task,
      user: actor,
      action: "close",
      details: "Task marked as done by #{actor.email}"
    )
```
- Records an audit log entry for the workflow action.

```ruby
    ServiceResult.success(task)
  end
```
- Returns the updated task on success.

```ruby
  private

  attr_reader :task, :actor
end
```
- Keeps internal dependencies private.

---

## `app/models/task.rb`

```ruby
has_many :task_audit_logs, dependent: :destroy
```
- Adds the audit log association to tasks.

```ruby
before_validation :normalize_title
```
- Keeps title normalization in place.

```ruby
# (Removed) after_create :add_system_comment
```
- Removes the previous side-effect callback in favor of services.

---

## `app/models/user.rb`

```ruby
has_many :task_audit_logs, dependent: :destroy
```
- Allows users to own audit log entries.

---

## `app/models/task_audit_log.rb`

```ruby
class TaskAuditLog < ApplicationRecord
  belongs_to :task
  belongs_to :user
```
- Defines the audit log model and its associations.

```ruby
  validates :action, presence: true, length: { maximum: 100 }
  validates :details, length: { maximum: 2000 }
end
```
- Validates action presence and bounds details length.

---

## `app/controllers/projects_controller.rb`

```ruby
result = CreateProjectWithDefaultTasks.call(user: current_user, params: project_params)
@project = result.value
authorize @project
```
- Uses a service to create the project and seed default tasks.

```ruby
if result.success?
  redirect_to @project, notice: "Project created"
else
  flash.now[:alert] = result.errors.join(", ")
  render :new, status: :unprocessable_entity
end
```
- Keeps the controller thin and handles success/failure results.

---

## `app/controllers/tasks_controller.rb`

```ruby
before_action :set_task, only: %i[show edit update destroy close]
```
- Ensures the task is loaded for the new `close` action.

```ruby
result = AssignTaskToUser.call(task: @task, assignee: current_user, actor: current_user)
```
- Replaces direct persistence with the assignment service.

```ruby
if result.success?
  redirect_to @task, notice: "Task created"
else
  flash.now[:alert] = result.errors.join(", ")
  render :new, status: :unprocessable_entity
end
```
- Handles service result in the controller.

```ruby
def close
  authorize @task
  result = CloseTaskWorkflow.call(task: @task, actor: current_user)

  if result.success?
    redirect_to @task, notice: "Task closed"
  else
    flash.now[:alert] = result.errors.join(", ")
    render :show, status: :unprocessable_entity
  end
end
```
- Adds a dedicated close action using the workflow service.

---

## `app/views/tasks/show.html.erb`

```erb
<% if @task.status != "done" %>
  <%= link_to "Close Task", close_task_path(@task), data: { turbo_method: :patch, turbo_confirm: "Mark this task as done?" } %>
<% end %>
```
- Adds a close action link for open tasks only.

---

## `config/routes.rb`

```ruby
resources :tasks, shallow: true do
  member do
    patch :close
  end
```
- Adds a member route for closing tasks.

---

## `db/migrate/20260203104933_create_task_audit_logs.rb`

```ruby
create_table :task_audit_logs do |t|
  t.references :task, null: false, foreign_key: true
  t.references :user, null: false, foreign_key: true
  t.string :action, null: false
  t.text :details
```
- Creates the task audit log table with required associations and action.

---

## `db/schema.rb`

```ruby
create_table "task_audit_logs" do |t|
  t.bigint "task_id", null: false
  t.bigint "user_id", null: false
  t.string "action", null: false
  t.text "details"
  t.datetime "created_at", null: false
  t.datetime "updated_at", null: false
  t.index ["task_id"], name: "index_task_audit_logs_on_task_id"
  t.index ["user_id"], name: "index_task_audit_logs_on_user_id"
end
```
- Shows the audit log table and indexes in the schema.

