# Phase 7 - Advanced ActiveRecord + Performance

This document explains the Phase 7 changes **line by line**.
Each file shows the key lines added or modified and what each line does.

> Feature summary: Adds Bullet for N+1 detection, introduces Task scopes,
> uses eager loading for performance, adds filters, wraps project creation in
> a transaction, and adds indexes for common query paths.

---

## `Gemfile`

```ruby
gem "bullet"
```
- Adds the Bullet gem (development-only) for N+1 detection.

---

## `Gemfile.lock`

```ruby
bullet (8.1.0)
  activesupport (>= 3.0.0)
  uniform_notifier (~> 1.16)
```
- Locks the Bullet version and dependencies.

```ruby
uniform_notifier (1.18.0)
```
- Adds Bullet's notifier dependency.

---

## `config/initializers/bullet.rb`

```ruby
if defined?(Bullet)
  Bullet.enable = true
  Bullet.alert = true
  Bullet.bullet_logger = true
  Bullet.console = true
  Bullet.rails_logger = true
  Bullet.add_footer = true
end
```
- Enables Bullet notifications (alerts, logs, console, footer) in development.

---

## `app/models/task.rb`

```ruby
scope :overdue, -> { where("due_date < ? AND status != ?", Date.current, "done") }
```
- Adds a scope for overdue tasks excluding completed ones.

```ruby
scope :open, -> { where(status: %w[open in_progress blocked]) }
```
- Adds a scope for tasks that are not done.

```ruby
scope :by_status, ->(status) { where(status: status) }
```
- Adds a param-driven status filter for use in controllers.

---

## `app/services/create_project_with_default_tasks.rb`

```ruby
errors = []

ActiveRecord::Base.transaction do
  unless project.save
    errors = project.errors.full_messages
    raise ActiveRecord::Rollback
  end
```
- Wraps project creation and task seeding in a transaction.
- Collects errors and rolls back if validation fails.

```ruby
  DEFAULT_TASK_TITLES.each do |title|
    task = project.tasks.new(title: title, status: "open", user: user)
    unless task.save
      errors = task.errors.full_messages
      raise ActiveRecord::Rollback
    end
```
- Ensures task creation is part of the same transaction.

```ruby
return ServiceResult.failure(errors, value: project) if errors.any?
```
- Returns a failure result if the transaction was rolled back.

---

## `app/controllers/projects_controller.rb`

```ruby
@tasks = policy_scope(Task).where(project: @project).includes(:user, :comments)
```
- Eager-loads users and comments to avoid N+1 queries on project show.

---

## `app/controllers/tasks_controller.rb`

```ruby
@tasks = policy_scope(Task).where(project: @project).includes(:user, :comments)
@tasks = @tasks.by_status(params[:status]) if params[:status].present?
```
- Eager-loads users/comments and applies a status filter when provided.

---

## `app/views/tasks/index.html.erb`

```erb
<p>
  Filter:
  <%= link_to "All", project_tasks_path(@project) %>
  <% Task::STATUSES.each do |status| %>
    <%= link_to status.titleize, project_tasks_path(@project, status: status) %>
  <% end %>
</p>
```
- Adds links to filter tasks by status.

```erb
— comments: <%= task.comments.size %>
```
- Displays comment counts (with eager loading to avoid N+1 queries).

---

## `db/migrate/20260203105551_add_indexes_to_tasks.rb`

```ruby
add_index :tasks, :status
add_index :tasks, :due_date
add_index :tasks, %i[project_id status]
```
- Adds indexes for common query patterns (status, due date, and project/status).

---

## `db/schema.rb`

```ruby
t.index ["status"], name: "index_tasks_on_status"
```
- Shows the new status index.

```ruby
t.index ["due_date"], name: "index_tasks_on_due_date"
```
- Shows the due_date index.

```ruby
t.index ["project_id", "status"], name: "index_tasks_on_project_id_and_status"
```
- Shows the composite index for project queries filtered by status.

