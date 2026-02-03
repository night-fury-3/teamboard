# Phase 8 - JSON API

This document explains the Phase 8 changes **line by line**.
Each file shows the key lines added or modified and what each line does.

> Feature summary: Adds versioned JSON API endpoints with token auth,
> Blueprinter serializers, pagination, filtering, and Rack Attack rate limiting.

---

## `Gemfile`

```ruby
gem "blueprinter"
gem "kaminari"
gem "rack-attack"
```
- Adds Blueprinter for serialization, Kaminari for pagination, and Rack Attack
  for throttling.

---

## `Gemfile.lock`

```ruby
blueprinter (1.2.1)
```
- Locks Blueprinter.

```ruby
kaminari (1.2.2)
  kaminari-activerecord (= 1.2.2)
  kaminari-actionview (= 1.2.2)
```
- Locks Kaminari and its Rails adapters.

```ruby
rack-attack (6.8.0)
```
- Locks Rack Attack.

---

## `config/application.rb`

```ruby
config.middleware.use Rack::Attack
```
- Inserts Rack Attack into the middleware stack.

---

## `config/initializers/rack_attack.rb`

```ruby
Rack::Attack.cache.store = ActiveSupport::Cache::MemoryStore.new
```
- Uses an in-memory store for throttling counters (development-friendly).

```ruby
Rack::Attack.throttle("api/ip", limit: 100, period: 1.minute) do |req|
  req.ip if req.path.start_with?("/api/")
end
```
- Rate-limits API requests by IP address.

```ruby
Rack::Attack.throttle("api/token", limit: 300, period: 5.minutes) do |req|
  next unless req.path.start_with?("/api/")

  token = req.get_header("HTTP_AUTHORIZATION").to_s.delete_prefix("Token ").strip
  token if token.present?
end
```
- Adds a separate throttle keyed by API token.

---

## `db/migrate/20260203105837_add_api_token_to_users.rb`

```ruby
require "securerandom"
```
- Pulls in token generation support for the migration.

```ruby
class AddApiTokenToUsers < ActiveRecord::Migration[8.1]
  class User < ApplicationRecord
  end
```
- Defines a minimal User model for backfilling tokens.

```ruby
  def up
    add_column :users, :api_token, :string
    add_index :users, :api_token, unique: true
```
- Adds a token column and a uniqueness index.

```ruby
    User.reset_column_information
    User.find_each do |user|
      user.update_columns(api_token: SecureRandom.hex(20))
    end
```
- Backfills tokens for existing users.

```ruby
    change_column_null :users, :api_token, false
  end
```
- Enforces non-null tokens.

```ruby
  def down
    remove_index :users, :api_token
    remove_column :users, :api_token
  end
end
```
- Removes the token column and index on rollback.

---

## `app/models/user.rb`

```ruby
has_secure_token :api_token
```
- Automatically generates API tokens for new users.

---

## `app/controllers/api/v1/base_controller.rb`

```ruby
class BaseController < ActionController::API
  include Pundit::Authorization
```
- Uses API-only controller base and enables Pundit.

```ruby
before_action :authenticate_api_user
```
- Enforces token authentication on every request.

```ruby
header = request.headers["Authorization"].to_s
token = header.delete_prefix("Token ").strip
@current_api_user = User.find_by(api_token: token)
```
- Reads the Authorization header and loads the user by token.

```ruby
render json: { error: "Unauthorized" }, status: :unauthorized
```
- Responds with 401 when token auth fails.

```ruby
def pundit_user
  current_api_user
end
```
- Tells Pundit to use the API user.

```ruby
def per_page
  params.fetch(:per, 20).to_i.clamp(1, 100)
end
```
- Applies a safe pagination limit.

```ruby
def pagination_meta(scope)
  {
    page: scope.current_page,
    per_page: scope.limit_value,
    total_pages: scope.total_pages,
    total_count: scope.total_count
  }
end
```
- Exposes pagination metadata for API responses.

---

## `app/controllers/api/v1/projects_controller.rb`

```ruby
projects = policy_scope(Project).order(created_at: :desc)
projects = projects.page(params[:page]).per(per_page)
```
- Applies Pundit scope and paginates the project list.

```ruby
render json: ProjectBlueprint.render(
  projects,
  view: :summary,
  root: :projects,
  meta: pagination_meta(projects)
)
```
- Serializes projects with Blueprinter and includes pagination metadata.

```ruby
project = Project.includes(tasks: %i[user comments]).find(params[:id])
authorize project
```
- Eager-loads tasks for detail view and checks authorization.

```ruby
project = current_api_user.projects.new(project_params)
```
- Ensures API-created projects are owned by the current user.

---

## `app/controllers/api/v1/tasks_controller.rb`

```ruby
authorize @project, :show?
```
- Ensures the API user can access the parent project.

```ruby
tasks = policy_scope(Task).where(project: @project).includes(:user)
```
- Applies Pundit scope and eager loads task owners.

```ruby
tasks = tasks.by_status(params[:status]) if params[:status].present?
```
- Adds API filtering by task status.

```ruby
result = AssignTaskToUser.call(task: task, assignee: current_api_user, actor: current_api_user)
```
- Reuses the service object to assign tasks and send notifications.

---

## `app/serializers/project_blueprint.rb`

```ruby
class ProjectBlueprint < Blueprinter::Base
  identifier :id

  fields :name, :description, :slug, :user_id, :created_at, :updated_at
```
- Defines a project serializer with key fields.

```ruby
view :summary do
  fields :name, :slug
end
```
- Adds a compact summary view for index responses.

```ruby
view :detail do
  association :tasks, blueprint: TaskBlueprint, view: :summary
end
```
- Includes task summaries in the detail view.

---

## `app/serializers/task_blueprint.rb`

```ruby
class TaskBlueprint < Blueprinter::Base
  identifier :id

  fields :title, :status, :due_date, :project_id, :user_id, :created_at, :updated_at
```
- Defines a task serializer with key fields.

```ruby
view :detail do
  association :comments, blueprint: CommentBlueprint
end
```
- Includes comments in the detail view.

---

## `app/serializers/comment_blueprint.rb`

```ruby
class CommentBlueprint < Blueprinter::Base
  identifier :id

  fields :body, :user_id, :task_id, :created_at
end
```
- Defines a comment serializer for API output.

---

## `config/routes.rb`

```ruby
namespace :api, defaults: { format: :json } do
  namespace :v1 do
    resources :projects do
      resources :tasks, only: %i[index create]
    end
    resources :tasks, only: %i[show update destroy]
  end
end
```
- Adds versioned JSON API endpoints for projects and tasks.

---

## `test/fixtures/users.yml`

```yaml
one:
  email: one@example.com
  encrypted_password: <%= Devise::Encryptor.digest(User, "password") %>
  api_token: token-one
  role: member
```
- Adds required fields (including api_token) for fixture users.

```yaml
two:
  email: two@example.com
  encrypted_password: <%= Devise::Encryptor.digest(User, "password") %>
  api_token: token-two
  role: manager
```
- Adds a second fixture user with a unique token.

---

## `db/schema.rb`

```ruby
t.string "api_token", null: false
```
- Shows the new api_token column on users.

```ruby
t.index ["api_token"], name: "index_users_on_api_token", unique: true
```
- Shows the unique index for API tokens.

