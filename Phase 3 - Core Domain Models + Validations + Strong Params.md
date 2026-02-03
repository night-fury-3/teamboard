# Phase 3 - Core Domain Models + Validations + Strong Params

This document explains the Phase 3 changes **line by line**.
Each file shows the key lines added or modified and what each line does.

> Feature summary: Adds `Task` and `Comment` domain models, relationships,
> validations, controllers, routes, and views with strong parameters.

---

## `app/models/project.rb`

```ruby
class Project < ApplicationRecord
  belongs_to :user
  has_many :tasks, dependent: :destroy
  has_many :comments, through: :tasks

  validates :name, presence: true, length: { maximum: 120 }
  validates :description, length: { maximum: 1000 }
end
```
- `class Project < ApplicationRecord` defines the model class.
- `belongs_to :user` enforces ownership by a user.
- `has_many :tasks, dependent: :destroy` creates the task association and
  deletes tasks when a project is deleted.
- `has_many :comments, through: :tasks` exposes comments via tasks.
- `validates :name, presence: true, length: { maximum: 120 }` requires a
  name and caps length.
- `validates :description, length: { maximum: 1000 }` caps description size.
- `end` ends the class.

---

## `app/models/user.rb`

```ruby
has_many :projects, dependent: :destroy
has_many :tasks, dependent: :destroy
has_many :comments, dependent: :destroy
```
- `has_many :projects, dependent: :destroy` keeps existing ownership behavior.
- `has_many :tasks, dependent: :destroy` allows users to own tasks.
- `has_many :comments, dependent: :destroy` allows users to own comments.

---

## `app/models/task.rb`

```ruby
class Task < ApplicationRecord
  belongs_to :project
  belongs_to :user

  has_many :comments, dependent: :destroy

  STATUSES = %w[open in_progress blocked done].freeze

  validates :title, presence: true, length: { maximum: 120 }
  validates :status, presence: true, inclusion: { in: STATUSES }
end
```
- `class Task < ApplicationRecord` defines the model class.
- `belongs_to :project` ties each task to a project.
- `belongs_to :user` ties each task to an owner.
- `has_many :comments, dependent: :destroy` links task comments and cleans
  them up on delete.
- `STATUSES = ...` defines the allowed workflow states.
- `validates :title, ...` ensures a non-empty, bounded title.
- `validates :status, ...` requires a valid workflow status.
- `end` ends the class.

---

## `app/models/comment.rb`

```ruby
class Comment < ApplicationRecord
  belongs_to :task
  belongs_to :user

  validates :body, presence: true, length: { maximum: 1000 }
end
```
- `class Comment < ApplicationRecord` defines the model class.
- `belongs_to :task` ties each comment to a task.
- `belongs_to :user` ties each comment to its author.
- `validates :body, ...` enforces presence and length limit.
- `end` ends the class.

---

## `app/controllers/projects_controller.rb`

```ruby
  def show
    authorize @project
    @tasks = policy_scope(Task).where(project: @project).includes(:user)
  end
```
- `def show` starts the show action.
- `authorize @project` enforces project authorization.
- `@tasks = ...` loads authorized tasks for this project and preloads owners.
- `end` ends the action.

---

## `app/controllers/tasks_controller.rb`

```ruby
class TasksController < ApplicationController
  before_action :authenticate_user!
  before_action :set_project, only: %i[index new create]
  before_action :set_task, only: %i[show edit update destroy]
```
- `class TasksController ...` defines the controller.
- `before_action :authenticate_user!` requires login for all actions.
- `before_action :set_project` loads the parent project when needed.
- `before_action :set_task` loads the task for member actions.

```ruby
  def index
    @tasks = policy_scope(Task).where(project: @project).includes(:user)
  end
```
- `def index` starts the list action.
- `@tasks = ...` scopes tasks through Pundit and preloads owners.
- `end` ends the action.

```ruby
  def show
    authorize @task
    @comments = @task.comments.includes(:user).order(created_at: :asc)
  end
```
- `def show` starts the show action.
- `authorize @task` enforces access rules.
- `@comments = ...` loads comments with author data.
- `end` ends the action.

```ruby
  def new
    @task = @project.tasks.new
    authorize @task
  end
```
- `def new` starts the new-task action.
- `@task = ...` builds an unsaved task for the form.
- `authorize @task` checks permission to create.
- `end` ends the action.

```ruby
  def create
    @task = @project.tasks.new(task_params)
    @task.user = current_user
    authorize @task

    if @task.save
      redirect_to @task, notice: "Task created"
    else
      render :new, status: :unprocessable_entity
    end
  end
```
- `def create` starts task creation.
- `@task = ...` builds a task from strong params.
- `@task.user = current_user` sets ownership explicitly.
- `authorize @task` enforces authorization.
- `if @task.save` attempts persistence.
- `redirect_to ...` sends the user to the task page on success.
- `render :new ...` re-renders the form on failure.
- `end` closes the action.

```ruby
  def edit
    authorize @task
  end
```
- `def edit` starts edit action.
- `authorize @task` checks permission to edit.
- `end` ends the action.

```ruby
  def update
    authorize @task

    if @task.update(task_params)
      redirect_to @task, notice: "Task updated"
    else
      render :edit, status: :unprocessable_entity
    end
  end
```
- `def update` starts the update action.
- `authorize @task` checks permission to update.
- `if @task.update(...)` applies updates.
- `redirect_to ...` on success.
- `render :edit ...` on failure.
- `end` ends the action.

```ruby
  def destroy
    authorize @task
    @task.destroy
    redirect_to project_tasks_path(@task.project), notice: "Task deleted"
  end
```
- `def destroy` starts deletion.
- `authorize @task` checks permission to destroy.
- `@task.destroy` removes the task.
- `redirect_to ...` returns to the project's task list.
- `end` ends the action.

```ruby
  private

  def set_project
    @project = Project.find(params[:project_id])
  end
```
- `private` marks helper methods private.
- `def set_project` starts the loader method.
- `Project.find(...)` loads the parent project.
- `end` ends the method.

```ruby
  def set_task
    @task = Task.find(params[:id])
  end
```
- `def set_task` starts task lookup.
- `Task.find(...)` loads the task by id.
- `end` ends the method.

```ruby
  def task_params
    params.require(:task).permit(:title, :status, :due_date)
  end
```
- `def task_params` starts strong params.
- `require/permit` whitelists only safe task fields.
- `end` ends the method and the controller class.

---

## `app/controllers/comments_controller.rb`

```ruby
class CommentsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_task, only: %i[new create]
  before_action :set_comment, only: %i[edit update destroy]
```
- `class CommentsController ...` defines the controller.
- `before_action :authenticate_user!` requires login.
- `before_action :set_task` loads a task for new/create.
- `before_action :set_comment` loads a comment for member actions.

```ruby
  def new
    @comment = @task.comments.new
    authorize @comment
  end
```
- `def new` starts the new-comment action.
- `@comment = ...` builds a comment for the form.
- `authorize @comment` checks permission.
- `end` ends the action.

```ruby
  def create
    @comment = @task.comments.new(comment_params)
    @comment.user = current_user
    authorize @comment

    if @comment.save
      redirect_to @task, notice: "Comment added"
    else
      render :new, status: :unprocessable_entity
    end
  end
```
- `def create` starts creation.
- `@comment = ...` builds from strong params.
- `@comment.user = current_user` sets the author explicitly.
- `authorize @comment` checks permission.
- `if @comment.save` persists the comment.
- `redirect_to @task` returns to the task on success.
- `render :new ...` re-renders on failure.
- `end` ends the action.

```ruby
  def edit
    authorize @comment
  end
```
- `def edit` starts edit action.
- `authorize @comment` enforces permission.
- `end` ends the action.

```ruby
  def update
    authorize @comment

    if @comment.update(comment_params)
      redirect_to @comment.task, notice: "Comment updated"
    else
      render :edit, status: :unprocessable_entity
    end
  end
```
- `def update` starts update action.
- `authorize @comment` enforces permission.
- `if @comment.update(...)` applies updates.
- `redirect_to ...` on success.
- `render :edit ...` on failure.
- `end` ends the action.

```ruby
  def destroy
    authorize @comment
    task = @comment.task
    @comment.destroy
    redirect_to task, notice: "Comment deleted"
  end
```
- `def destroy` starts deletion.
- `authorize @comment` checks permission.
- `task = ...` stores task for redirect.
- `@comment.destroy` removes the record.
- `redirect_to task` returns to the task page.
- `end` ends the action.

```ruby
  private

  def set_task
    @task = Task.find(params[:task_id])
  end
```
- `private` marks helper methods private.
- `def set_task` starts the loader method.
- `Task.find(...)` loads the parent task.
- `end` ends the method.

```ruby
  def set_comment
    @comment = Comment.find(params[:id])
  end
```
- `def set_comment` starts comment lookup.
- `Comment.find(...)` loads the comment by id.
- `end` ends the method.

```ruby
  def comment_params
    params.require(:comment).permit(:body)
  end
```
- `def comment_params` starts strong params.
- `require/permit` whitelists only the comment body.
- `end` ends the method and the controller class.

---

## `app/policies/task_policy.rb`

```ruby
class TaskPolicy < ApplicationPolicy
  def index?
    true
  end
```
- `class TaskPolicy ...` defines the policy.
- `def index?` starts the list permission check.
- `true` allows listing (scope still restricts data).
- `end` ends the method.

```ruby
  def show?
    user.admin? || owns_task? || owns_project?
  end
```
- `def show?` starts view permission check.
- `user.admin? || ...` allows admins, task owners, or project owners.
- `end` ends the method.

```ruby
  def create?
    user.admin? || user.manager? || user.member?
  end
```
- `def create?` starts create permission.
- `user.admin? || ...` allows any authenticated role.
- `end` ends the method.

```ruby
  def update?
    user.admin? || owns_task? || owns_project?
  end
```
- `def update?` starts update permission.
- `user.admin? || ...` allows admins, task owners, or project owners.
- `end` ends the method.

```ruby
  def destroy?
    user.admin? || owns_task? || owns_project?
  end
```
- `def destroy?` starts destroy permission.
- `user.admin? || ...` allows admins, task owners, or project owners.
- `end` ends the method.

```ruby
  class Scope < Scope
    def resolve
      return scope.all if user.admin?

      scope.joins(:project)
           .where("tasks.user_id = :id OR projects.user_id = :id", id: user.id)
    end
  end
```
- `class Scope < Scope` defines the Pundit scope.
- `def resolve` starts the scope logic.
- `return scope.all if user.admin?` gives admins full access.
- `scope.joins(:project)` joins projects for ownership checks.
- `where(...)` limits to tasks owned by the user or the user's projects.
- `end` closes `resolve` and `Scope`.

```ruby
  private

  def owns_task?
    record.user_id == user.id
  end
```
- `private` marks helper methods private.
- `def owns_task?` checks task ownership.
- `record.user_id == user.id` compares owner ids.
- `end` ends the method.

```ruby
  def owns_project?
    record.project.user_id == user.id
  end
end
```
- `def owns_project?` checks if the user owns the parent project.
- `record.project.user_id == user.id` compares project owner ids.
- `end` ends the method and policy.

---

## `app/policies/comment_policy.rb`

```ruby
class CommentPolicy < ApplicationPolicy
  def create?
    user.admin? || user.manager? || user.member?
  end
```
- `class CommentPolicy ...` defines the policy.
- `def create?` starts create permission.
- `user.admin? || ...` allows any authenticated role.
- `end` ends the method.

```ruby
  def update?
    user.admin? || owns_comment? || owns_project?
  end
```
- `def update?` starts update permission.
- `user.admin? || ...` allows admins, comment owners, or project owners.
- `end` ends the method.

```ruby
  def destroy?
    user.admin? || owns_comment? || owns_project?
  end
```
- `def destroy?` starts destroy permission.
- `user.admin? || ...` allows admins, comment owners, or project owners.
- `end` ends the method.

```ruby
  class Scope < Scope
    def resolve
      return scope.all if user.admin?

      scope.joins(task: :project)
           .where("comments.user_id = :id OR projects.user_id = :id", id: user.id)
    end
  end
```
- `class Scope < Scope` defines the Pundit scope.
- `def resolve` starts scope logic.
- `return scope.all if user.admin?` grants full access to admins.
- `scope.joins(task: :project)` joins tasks and projects for ownership checks.
- `where(...)` limits to comments by the user or on their projects.
- `end` closes `resolve` and `Scope`.

```ruby
  private

  def owns_comment?
    record.user_id == user.id
  end
```
- `private` marks helper methods private.
- `def owns_comment?` checks if the comment belongs to the user.
- `record.user_id == user.id` compares owner ids.
- `end` ends the method.

```ruby
  def owns_project?
    record.task.project.user_id == user.id
  end
end
```
- `def owns_project?` checks if the user owns the parent project.
- `record.task.project.user_id == user.id` compares project owner ids.
- `end` ends the method and policy.

---

## `config/routes.rb`

```ruby
resources :projects do
  resources :tasks, shallow: true do
    resources :comments, shallow: true, only: %i[new create edit update destroy]
  end
end
```
- `resources :projects do` starts nested routing for projects.
- `resources :tasks, shallow: true` nests tasks under projects but uses
  shallow routes for member actions.
- `resources :comments, shallow: true, only: ...` nests comments under tasks
  and limits to create/edit/destroy actions.
- `end` closes the nested resources.

---

## `app/views/projects/_form.html.erb`

```erb
<%= form_with model: @project do |f| %>
```
- Starts a form bound to the project record.

```erb
  <% if @project.errors.any? %>
```
- Checks for validation errors.

```erb
      <h2><%= pluralize(@project.errors.count, "error") %> prevented this project from saving:</h2>
```
- Displays a count of errors.

```erb
        <% @project.errors.full_messages.each do |message| %>
```
- Iterates over error messages.

```erb
          <li><%= message %></li>
```
- Renders each error message.

```erb
  <p><%= f.label :name %><br><%= f.text_field :name %></p>
```
- Label and input for the project name.

```erb
  <p><%= f.label :description %><br><%= f.text_area :description %></p>
```
- Label and textarea for the description.

```erb
  <%= f.submit %>
```
- Submits the form (text chosen by Rails).

```erb
<% end %>
```
- Ends the form.

---

## `app/views/projects/new.html.erb`

```erb
<h1>New Project</h1>
```
- Page heading.

```erb
<%= render "form", project: @project %>
```
- Renders the shared project form partial.

```erb
<p><%= link_to "Back", projects_path %></p>
```
- Link back to the project list.

---

## `app/views/projects/edit.html.erb`

```erb
<h1>Edit Project</h1>
```
- Page heading.

```erb
<%= render "form", project: @project %>
```
- Reuses the shared project form partial.

```erb
<p><%= link_to "Back", @project %></p>
```
- Link back to the project show page.

---

## `app/views/projects/show.html.erb`

```erb
<h2>Tasks</h2>
```
- Adds a tasks section heading.

```erb
<p><%= link_to "View all tasks", project_tasks_path(@project) %></p>
```
- Links to the project's task list.

```erb
<p><%= link_to "New task", new_project_task_path(@project) %></p>
```
- Links to the new task form.

```erb
<ul>
  <% @tasks.each do |task| %>
```
- Starts a list and loops through tasks.

```erb
    <li>
      <%= link_to task.title, task %>
      (<%= task.status %>) — owner: <%= task.user.email %>
    </li>
```
- Shows each task title, status, and owner.

```erb
  <% end %>
</ul>
```
- Ends the loop and list.

---

## `app/views/tasks/_form.html.erb`

```erb
<%= form_with model: [(@project || @task.project), @task] do |f| %>
```
- Builds a nested form for tasks under a project.

```erb
  <% if @task.errors.any? %>
```
- Checks for validation errors.

```erb
      <h2><%= pluralize(@task.errors.count, "error") %> prevented this task from saving:</h2>
```
- Displays the error count.

```erb
        <% @task.errors.full_messages.each do |message| %>
```
- Iterates over error messages.

```erb
          <li><%= message %></li>
```
- Displays each error message.

```erb
  <p><%= f.label :title %><br><%= f.text_field :title %></p>
```
- Label and input for the title.

```erb
  <p><%= f.label :status %><br><%= f.select :status, Task::STATUSES %></p>
```
- Status selector limited to allowed values.

```erb
  <p><%= f.label :due_date %><br><%= f.date_field :due_date %></p>
```
- Date input for the due date.

```erb
  <%= f.submit %>
```
- Submit button.

```erb
<% end %>
```
- Ends the form.

---

## `app/views/tasks/index.html.erb`

```erb
<h1>Tasks for <%= @project.name %></h1>
```
- Page heading that includes the project name.

```erb
<p><%= link_to "New Task", new_project_task_path(@project) %></p>
```
- Link to create a new task.

```erb
<ul>
  <% @tasks.each do |task| %>
```
- Starts a list and loops through tasks.

```erb
    <li>
      <%= link_to task.title, task %>
      (<%= task.status %>)
      due <%= task.due_date || "not set" %>
      — owner: <%= task.user.email %>
      <%= link_to "Edit", edit_task_path(task) %>
      <%= link_to "Delete", task, data: { turbo_method: :delete, turbo_confirm: "Are you sure?" } %>
    </li>
```
- Shows task details and edit/delete links.

```erb
  <% end %>
</ul>
```
- Ends the loop and list.

```erb
<p><%= link_to "Back to Project", @project %></p>
```
- Link back to the project page.

---

## `app/views/tasks/show.html.erb`

```erb
<h1><%= @task.title %></h1>
```
- Displays the task title.

```erb
<p>Status: <%= @task.status %></p>
```
- Shows the task status.

```erb
<p>Due date: <%= @task.due_date || "not set" %></p>
```
- Shows the due date or a fallback.

```erb
<p>Owner: <%= @task.user.email %></p>
```
- Shows the owner email.

```erb
<p>Project: <%= link_to @task.project.name, @task.project %></p>
```
- Links back to the parent project.

```erb
<p>
  <%= link_to "Edit", edit_task_path(@task) %>
  <%= link_to "Back to Tasks", project_tasks_path(@task.project) %>
</p>
```
- Links to edit and back to the task list.

```erb
<h2>Comments</h2>
<p><%= link_to "Add Comment", new_task_comment_path(@task) %></p>
```
- Adds a comments section and link to add a comment.

```erb
<ul>
  <% @comments.each do |comment| %>
```
- Starts the comment list and loop.

```erb
    <li>
      <strong><%= comment.user.email %>:</strong>
      <%= comment.body %>
      <%= link_to "Edit", edit_comment_path(comment) %>
      <%= link_to "Delete", comment, data: { turbo_method: :delete, turbo_confirm: "Are you sure?" } %>
    </li>
```
- Renders each comment with edit/delete actions.

```erb
  <% end %>
</ul>
```
- Ends the loop and list.

---

## `app/views/tasks/new.html.erb`

```erb
<h1>New Task</h1>
```
- Page heading.

```erb
<%= render "form", task: @task %>
```
- Renders the shared task form.

```erb
<p><%= link_to "Back", project_tasks_path(@project) %></p>
```
- Link back to the task list.

---

## `app/views/tasks/edit.html.erb`

```erb
<h1>Edit Task</h1>
```
- Page heading.

```erb
<%= render "form", task: @task %>
```
- Reuses the shared task form.

```erb
<p><%= link_to "Back", @task %></p>
```
- Link back to the task show page.

---

## `app/views/comments/_form.html.erb`

```erb
<%= form_with model: [(@task || @comment.task), @comment] do |f| %>
```
- Builds a nested form for comments under a task.

```erb
  <% if @comment.errors.any? %>
```
- Checks for validation errors.

```erb
      <h2><%= pluralize(@comment.errors.count, "error") %> prevented this comment from saving:</h2>
```
- Displays error count.

```erb
        <% @comment.errors.full_messages.each do |message| %>
```
- Loops through error messages.

```erb
          <li><%= message %></li>
```
- Renders each error message.

```erb
  <p><%= f.label :body %><br><%= f.text_area :body %></p>
```
- Textarea for comment body.

```erb
  <%= f.submit %>
```
- Submit button.

```erb
<% end %>
```
- Ends the form.

---

## `app/views/comments/new.html.erb`

```erb
<h1>New Comment</h1>
```
- Page heading.

```erb
<%= render "form", comment: @comment %>
```
- Renders the shared comment form.

```erb
<p><%= link_to "Back", @task %></p>
```
- Link back to the task show page.

---

## `app/views/comments/edit.html.erb`

```erb
<h1>Edit Comment</h1>
```
- Page heading.

```erb
<%= render "form", comment: @comment %>
```
- Reuses the shared comment form.

```erb
<p><%= link_to "Back", @comment.task %></p>
```
- Link back to the task show page.

---

## `db/migrate/20260203103845_create_tasks.rb`

```ruby
class CreateTasks < ActiveRecord::Migration[8.1]
  def change
    create_table :tasks do |t|
      t.string :title, null: false
      t.string :status, null: false, default: "open"
      t.date :due_date
      t.references :project, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true

      t.timestamps
    end
  end
end
```
- `class CreateTasks ...` defines the migration.
- `def change` starts the migration changes.
- `create_table :tasks` creates the tasks table.
- `t.string :title, null: false` enforces a required title.
- `t.string :status, null: false, default: "open"` sets a default status.
- `t.date :due_date` adds an optional due date.
- `t.references :project ...` adds a required project foreign key.
- `t.references :user ...` adds a required user foreign key.
- `t.timestamps` adds created/updated timestamps.
- `end` closes the block and class.

---

## `db/migrate/20260203103849_create_comments.rb`

```ruby
class CreateComments < ActiveRecord::Migration[8.1]
  def change
    create_table :comments do |t|
      t.text :body, null: false
      t.references :task, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true

      t.timestamps
    end
  end
end
```
- `class CreateComments ...` defines the migration.
- `def change` starts the migration changes.
- `create_table :comments` creates the comments table.
- `t.text :body, null: false` enforces a required comment body.
- `t.references :task ...` adds a required task foreign key.
- `t.references :user ...` adds a required user foreign key.
- `t.timestamps` adds created/updated timestamps.
- `end` closes the block and class.

---

## `test/fixtures/tasks.yml`

```yaml
one:
  title: MyString
  status: open
  due_date: 2026-02-03
  project: one
  user: one
```
- Defines a valid task fixture.
- Uses a valid `status` that matches the model validation.

```yaml
two:
  title: MyString
  status: blocked
  due_date: 2026-02-03
  project: two
  user: two
```
- Defines a second valid task fixture.

---

## `test/fixtures/comments.yml`

```yaml
one:
  body: MyText
  task: one
  user: one
```
- Defines a comment fixture tied to a task and user.

```yaml
two:
  body: MyText
  task: two
  user: two
```
- Defines a second comment fixture.

---

## `db/schema.rb`

```ruby
create_table "tasks" do |t|
  t.string "title", null: false
  t.string "status", default: "open", null: false
  t.date "due_date"
  t.bigint "project_id", null: false
  t.bigint "user_id", null: false
  t.datetime "created_at", null: false
  t.datetime "updated_at", null: false
  t.index ["project_id"], name: "index_tasks_on_project_id"
  t.index ["user_id"], name: "index_tasks_on_user_id"
end
```
- Snapshot of the tasks table with indexes and constraints.

```ruby
create_table "comments" do |t|
  t.text "body", null: false
  t.bigint "task_id", null: false
  t.bigint "user_id", null: false
  t.datetime "created_at", null: false
  t.datetime "updated_at", null: false
  t.index ["task_id"], name: "index_comments_on_task_id"
  t.index ["user_id"], name: "index_comments_on_user_id"
end
```
- Snapshot of the comments table with indexes and constraints.

