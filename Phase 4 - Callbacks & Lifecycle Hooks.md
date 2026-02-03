# Phase 4 - Callbacks & Lifecycle Hooks

This document explains the Phase 4 changes **line by line**.
Each file shows the key lines added or modified and what each line does.

> Feature summary: Adds normalization callbacks, project slugs, and an
> after-commit job hook. Also introduces a deliberate "bad callback" on Task
> for later refactoring.

---

## `app/models/user.rb`

```ruby
before_validation :set_default_role, on: :create
before_validation :normalize_email
```
- `before_validation :set_default_role, on: :create` keeps the default role.
- `before_validation :normalize_email` ensures email formatting is consistent.

```ruby
private
```
- Marks the helper methods below as private.

```ruby
def normalize_email
  self.email = email.to_s.strip.downcase
end
```
- `def normalize_email` defines the callback.
- `email.to_s.strip.downcase` trims whitespace and lowercases the email.
- `end` closes the method.

---

## `app/models/project.rb`

```ruby
validates :slug, presence: true, uniqueness: true
```
- Ensures every project has a unique slug.

```ruby
before_validation :normalize_name
before_validation :set_slug, on: :create
after_commit :enqueue_project_created_notification, on: :create
```
- `before_validation :normalize_name` cleans up the name.
- `before_validation :set_slug, on: :create` generates the slug on create.
- `after_commit :enqueue_project_created_notification, on: :create` triggers
  a background job only after the database commit succeeds.

```ruby
private
```
- Marks helper methods below as private.

```ruby
def normalize_name
  self.name = name.to_s.strip.squish
end
```
- Strips extra whitespace from the project name.

```ruby
def set_slug
  self.slug ||= name.to_s.parameterize
end
```
- Generates a URL-safe slug from the name if none is set.

```ruby
def enqueue_project_created_notification
  ProjectCreatedNotificationJob.perform_later(id)
end
```
- Enqueues a background job after create.

---

## `app/models/task.rb`

```ruby
before_validation :normalize_title
after_create :add_system_comment
```
- `before_validation :normalize_title` cleans the task title.
- `after_create :add_system_comment` is a deliberate "bad callback" that
  creates a comment as a side effect (to refactor later).

```ruby
private
```
- Marks helper methods below as private.

```ruby
def normalize_title
  self.title = title.to_s.strip.squish
end
```
- Trims and squishes whitespace in the task title.

```ruby
def add_system_comment
  comments.create!(user: user, body: "Task created")
end
```
- Creates a comment automatically after task creation.

---

## `app/jobs/project_created_notification_job.rb`

```ruby
class ProjectCreatedNotificationJob < ApplicationJob
  queue_as :default
```
- Defines the job class and uses the default queue.

```ruby
  def perform(project_id)
    project = Project.find_by(id: project_id)
    return unless project

    Rails.logger.info("Project created: #{project.id} - #{project.name}")
  end
end
```
- `perform` loads the project by id.
- `return unless project` safely exits if it was deleted.
- `Rails.logger.info(...)` logs a notification (placeholder behavior).
- `end` closes the method and class.

---

## `db/migrate/20260203104457_add_slug_to_projects.rb`

```ruby
class AddSlugToProjects < ActiveRecord::Migration[8.1]
  class Project < ApplicationRecord
  end
```
- Defines the migration and a minimal inner model for data backfill.

```ruby
  def up
    add_column :projects, :slug, :string
    add_index :projects, :slug, unique: true
```
- Adds the `slug` column and a unique index.

```ruby
    Project.reset_column_information
    Project.find_each do |project|
      base = project.name.to_s.parameterize
      base = "project-#{project.id}" if base.blank?
      project.update_columns(slug: base)
    end
```
- Reloads column info and backfills slugs for existing rows.
- Falls back to `project-<id>` if a name is blank.

```ruby
    change_column_null :projects, :slug, false
  end
```
- Enforces `slug` as required after backfill.

```ruby
  def down
    remove_index :projects, :slug
    remove_column :projects, :slug
  end
end
```
- Rolls the change back by removing the index and column.

---

## `db/schema.rb`

```ruby
create_table "projects" do |t|
  t.string "name"
  t.string "string"
  t.text "description"
  t.bigint "user_id", null: false
  t.string "slug", null: false
```
- Reflects the new `slug` column in the projects table.

```ruby
t.index ["slug"], name: "index_projects_on_slug", unique: true
```
- Shows the unique index on `slug`.

