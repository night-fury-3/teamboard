# Authorization with Pundit + RBAC

This document explains the staged changes **line by line**.  
Each file is shown with the new lines and a short explanation for each line.

> Feature summary: Adds a `Project` model with CRUD pages, Pundit
> authorization, user roles, and project ownership scoped to users.

---

## `Gemfile`

```ruby
gem "pundit"
```
- Adds the Pundit gem for authorization policies.

---

## `Gemfile.lock`

```ruby
pundit (2.5.2)
  activesupport (>= 3.0.0)
```
- Locks the Pundit gem version and its dependency.

```ruby
pundit
```
- Adds `pundit` to the dependency list.

```ruby
pundit (2.5.2) sha256=...
```
- Records the checksum for the locked Pundit version.

---

## `app/controllers/application_controller.rb`

```ruby
include Pundit::Authorization
```
- Mixes Pundit helpers into all controllers (e.g., `authorize`, `policy_scope`).

```ruby
rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized
```
- Catches authorization failures and routes them to a handler method.

```ruby
private
```
- Marks subsequent methods as private.

```ruby
def user_not_authorized
```
- Starts the handler method for authorization errors.

```ruby
  flash[:alert] = "You are not authorized to perform this action."
```
- Sets a flash message shown to the user.

```ruby
  redirect_back(fallback_location: root_path)
```
- Redirects the user back to the previous page or to `/` if no referrer.

```ruby
end
```
- Ends the method.

---

## `app/controllers/projects_controller.rb`

```ruby
class ProjectsController < ApplicationController
```
- Defines the controller for `Project` CRUD.

```ruby
  before_action :authenticate_user!
```
- Requires the user to be logged in for all actions.

```ruby
  before_action :set_project, only: %i[show edit update destroy]
```
- Loads the project record before the listed actions.

```ruby
  def index
```
- Starts the list action.

```ruby
    @projects = policy_scope(Project)
```
- Retrieves only projects the user is allowed to see (Pundit scope).

```ruby
  end
```
- Ends `index`.

```ruby
  def show
```
- Starts the show action.

```ruby
    authorize @project
```
- Checks the user can view this project.

```ruby
  end
```
- Ends `show`.

```ruby
  def new
```
- Starts the new-project form action.

```ruby
    @project = current_user.projects.new
```
- Builds an unsaved project belonging to the current user.

```ruby
    authorize @project
```
- Checks the user can create a project.

```ruby
  end
```
- Ends `new`.

```ruby
  def create
```
- Starts the create action.

```ruby
    @project = current_user.projects.new(project_params)
```
- Builds a project from form params and sets ownership.

```ruby
    authorize @project
```
- Checks the user can create this project.

```ruby
    if @project.save
```
- Attempts to persist the project.

```ruby
      redirect_to @project, notice: "Project created"
```
- On success, go to show page with a flash notice.

```ruby
    else
```
- If validation fails…

```ruby
      render :new, status: :unprocessable_entity
```
- Re-render the form with HTTP 422.

```ruby
    end
```
- Ends `if`.

```ruby
  end
```
- Ends `create`.

```ruby
  def edit
```
- Starts the edit form action.

```ruby
    authorize @project
```
- Checks the user can edit this project.

```ruby
  end
```
- Ends `edit`.

```ruby
  def update
```
- Starts the update action.

```ruby
    authorize @project
```
- Checks the user can update this project.

```ruby
    if @project.update(project_params)
```
- Applies changes and attempts to save.

```ruby
      redirect_to @project, notice: "Project updated"
```
- On success, show the project with a notice.

```ruby
    else
```
- On failure…

```ruby
      render :edit, status: :unprocessable_entity
```
- Re-render edit with HTTP 422.

```ruby
    end
```
- Ends `if`.

```ruby
  end
```
- Ends `update`.

```ruby
  def destroy
```
- Starts the delete action.

```ruby
    authorize @project
```
- Checks the user can delete this project.

```ruby
    @project.destroy
```
- Deletes the project.

```ruby
    redirect_to projects_path, notice: "Project deleted"
```
- Redirects back to the project list with a notice.

```ruby
  end
```
- Ends `destroy`.

```ruby
  private
```
- Marks helper methods below as private.

```ruby
  def set_project
```
- Starts the loader method.

```ruby
    @project = Project.find(params[:id])
```
- Finds the project based on the URL `:id`.

```ruby
  end
```
- Ends `set_project`.

```ruby
  def project_params
```
- Starts strong params method.

```ruby
    params.require(:project).permit(:name, :description)
```
- Only allows `name` and `description` to be mass-assigned.

```ruby
  end
```
- Ends `project_params`.

```ruby
end
```
- Ends the controller class.

---

## `app/helpers/projects_helper.rb`

```ruby
module ProjectsHelper
```
- Defines the helper module (currently empty).

```ruby
end
```
- Ends the module.

---

## `app/models/project.rb`

```ruby
class Project < ApplicationRecord
```
- Defines the Project model.

```ruby
  belongs_to :user
```
- Each project must be owned by a user.

```ruby
  validates :name, presence: true
```
- Enforces a project name.

```ruby
end
```
- Ends the model.

---

## `app/models/user.rb`

```ruby
has_many :projects, dependent: :destroy
```
- A user can own many projects; deleting the user deletes their projects.

```ruby
ROLES = %w[admin manager member].freeze
```
- Lists valid roles.

```ruby
def admin?
  role == "admin"
end
```
- Checks if user is admin.

```ruby
def manager?
  role == "manager"
end
```
- Checks if user is manager.

```ruby
def member?
  role == "member" || role.blank?
end
```
- Treats blank role as member by default.

```ruby
before_validation :set_default_role, on: :create
```
- Ensures new users get a role before validation.

```ruby
private
```
- Marks methods below as private.

```ruby
def set_default_role
  self.role ||= "member"
end
```
- Assigns the default role.

---

## `app/policies/application_policy.rb`

```ruby
class ApplicationPolicy
```
- Base policy for all models.

```ruby
attr_reader :user, :record
```
- Exposes the current user and the record being authorized.

```ruby
def initialize(user, record)
  @user = user
  @record = record
end
```
- Stores the user and the record for use in policy methods.

```ruby
def index?; false; end
def show?; false; end
def create?; false; end
def update?; false; end
def destroy?; false; end
```
- Default deny-all policy.

```ruby
def new?
  create?
end
```
- `new` is allowed if `create` is allowed.

```ruby
def edit?
  update?
end
```
- `edit` is allowed if `update` is allowed.

```ruby
class Scope
```
- Base class for policy scopes.

```ruby
  def initialize(user, scope)
    @user = user
    @scope = scope
  end
```
- Stores the user and the query scope.

```ruby
  def resolve
    raise NoMethodError, "You must define #resolve in #{self.class}"
  end
```
- Requires subclasses to define scope logic.

```ruby
  private

  attr_reader :user, :scope
```
- Restricts access and provides readers.

```ruby
end
```
- Ends `Scope` and `ApplicationPolicy`.

---

## `app/policies/project_policy.rb`

```ruby
class ProjectPolicy < ApplicationPolicy
```
- Policy for `Project`.

```ruby
def index?
  true
end
```
- Allows listing projects (scoped separately).

```ruby
def show?
  user.admin? || record.user_id == user.id
end
```
- Allows viewing if admin or owner.

```ruby
def create?
  user.admin? || user.manager? || user.member?
end
```
- Allows create for admin/manager/member.

```ruby
def new?
  create?
end
```
- New form allowed if create allowed.

```ruby
def update?
  user.admin? || record.user_id == user.id
end
```
- Update allowed for admin or owner.

```ruby
def edit?
  update?
end
```
- Edit form allowed if update allowed.

```ruby
def destroy?
  user.admin? || record.user_id == user.id
end
```
- Destroy allowed for admin or owner.

```ruby
class Scope < Scope
  def resolve
    return scope.all if user.admin?
    scope.where(user_id: user.id)
  end
end
```
- Admin sees all projects; others see only their own.

---

## `app/views/projects/index.html.erb`

```erb
<h1>Projects</h1>
```
- Page heading.

```erb
<p><%= link_to "New Project", new_project_path %></p>
```
- Link to the new project form.

```erb
<ul>
  <% @projects.each do |p| %>
```
- Loop through each authorized project.

```erb
    <li>
      <%= link_to p.name, p %>
      <%= link_to "Edit", edit_project_path(p) %>
      <%= link_to "Delete", p, data: { turbo_method: :delete, turbo_confirm: "Are you sure?" } %>
    </li>
```
- Shows links to view, edit, and delete each project.

```erb
  <% end %>
</ul>
```
- Ends the list and loop.

---

## `app/views/projects/new.html.erb`

```erb
<h1>New Project</h1>
```
- Page heading.

```erb
<%= form_with model: @project do |f| %>
```
- Starts a form bound to `@project`.

```erb
  <p><%= f.label :name %><br><%= f.text_field :name %></p>
```
- Label and input for name.

```erb
  <p><%= f.label :description %><br><%= f.text_area :description %></p>
```
- Label and textarea for description.

```erb
  <%= f.submit "Create" %>
```
- Submit button.

```erb
<% end %>
```
- Ends the form.

---

## `app/views/projects/show.html.erb`

```erb
<h1><%= @project.name %></h1>
```
- Shows project name.

```erb
<p><%= @project.description %></p>
```
- Shows description.

```erb
<p>Owner: <%= @project.user.email %></p>
```
- Shows the owner's email.

```erb
<p>
  <%= link_to "Back", projects_path %>
  <%= link_to "Edit", edit_project_path(@project) %>
</p>
```
- Links to list and edit.

---

## `app/views/projects/edit.html.erb`

```erb
<h1>Projects#edit</h1>
<p>Find me in app/views/projects/edit.html.erb</p>
```
- Placeholder view for edit (not yet a real form).

---

## `app/views/projects/create.html.erb`

```erb
<h1>Projects#create</h1>
<p>Find me in app/views/projects/create.html.erb</p>
```
- Placeholder view (create usually redirects, not rendered).

---

## `app/views/projects/update.html.erb`

```erb
<h1>Projects#update</h1>
<p>Find me in app/views/projects/update.html.erb</p>
```
- Placeholder view (update usually redirects, not rendered).

---

## `app/views/projects/destroy.html.erb`

```erb
<h1>Projects#destroy</h1>
<p>Find me in app/views/projects/destroy.html.erb</p>
```
- Placeholder view (destroy usually redirects, not rendered).

---

## `config/routes.rb`

```ruby
resources :projects
```
- Generates all RESTful routes for projects:
  - `index`, `show`, `new`, `create`, `edit`, `update`, `destroy`.

---

## `db/migrate/20260203080358_add_role_to_users.rb`

```ruby
class AddRoleToUsers < ActiveRecord::Migration[8.1]
```
- Starts a migration to add roles.

```ruby
  def change
    add_column :users, :role, :string
  end
```
- Adds a `role` column to users.

---

## `db/migrate/20260203091440_create_projects.rb`

```ruby
class CreateProjects < ActiveRecord::Migration[8.1]
```
- Migration to create projects table.

```ruby
  def change
    create_table :projects do |t|
      t.string :name
      t.string :string
      t.text :description
      t.references :user, null: false, foreign_key: true

      t.timestamps
    end
  end
```
- Adds columns `name`, `string` (likely unintended), `description`,
  and a required `user_id` foreign key.

---

## `db/schema.rb`

```ruby
create_table "projects" ...
```
- Reflects the new projects table with all columns and indexes.

```ruby
t.string "role"
```
- Adds role to users table.

```ruby
add_foreign_key "projects", "users"
```
- Enforces ownership via foreign key.

---

## `test/controllers/projects_controller_test.rb`

```ruby
get projects_index_url
get projects_show_url
...
```
- Placeholder tests for each action.  
- Note: these use named routes that are not standard with `resources :projects`
  and may need updating to `projects_url`, `new_project_url`, etc.

---

## `test/fixtures/projects.yml`

```yaml
one:
  name: MyString
  string: MyString
  description: MyText
  user: one
```
- Defines a sample project fixture linked to user fixture `one`.

```yaml
two:
  name: MyString
  string: MyString
  description: MyText
  user: two
```
- Defines a second fixture.

---

## `test/models/project_test.rb`

```ruby
class ProjectTest < ActiveSupport::TestCase
  # test "the truth" do
  #   assert true
  # end
end
```
- Skeleton test file (no actual tests yet).

---

## `test/policies/projects_policy_test.rb`

```ruby
class ProjectsPolicyTest < ActiveSupport::TestCase
  def test_scope; end
  def test_show; end
  def test_create; end
  def test_update; end
  def test_destroy; end
end
```
- Empty policy tests as placeholders.

