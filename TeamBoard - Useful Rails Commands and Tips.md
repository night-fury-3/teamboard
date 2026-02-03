# TeamBoard - Useful Rails Commands and Tips

This guide lists useful Rails commands and workflow tips specifically for this
TeamBoard project. Use it as a quick reference while building features or
debugging.

---

## Setup and Environment

- `bundle install`
  - Install all Ruby gems for the project.
- `bin/rails db:create`
  - Create development and test databases.
- `bin/rails db:migrate`
  - Run database migrations.
- `bin/rails db:rollback`
  - Roll back the last migration (useful when a migration needs edits).
- `bin/rails db:reset`
  - Drop, recreate, and migrate the DB (destructive).
- `bin/rails db:seed`
  - Seed the database if `db/seeds.rb` is configured.

---

## Running the App

- `bin/rails server`
  - Start the Rails server (development).
- `RAILS_ENV=production bin/rails server`
  - Test production settings locally.
- `bin/rails console`
  - Open a Rails console with app context.

---

## Commands Used in TeamBoard (Project Specific)

- `rails new teamboard -d postgresql`
  - Create the app with PostgreSQL.
- `bin/rails db:create`
  - Create development and test databases.
- `bin/rails generate devise:install`
  - Set up Devise.
- `bin/rails generate devise User`
  - Create the Devise User model.
- `bin/rails generate migration AddRoleToUsers role:string`
  - Add role column for RBAC.
- `bin/rails generate model Project name:string description:text user:references`
  - Create the Project domain model.
- `bin/rails generate model Task title:string status:string due_date:date project:references user:references`
  - Create the Task domain model.
- `bin/rails generate model Comment body:text task:references user:references`
  - Create the Comment domain model.
- `bin/rails generate model TaskAuditLog task:references user:references action:string details:text`
  - Add audit logs for task workflows.
- `bin/rails generate migration AddSlugToProjects slug:string`
  - Add project slugs.
- `bin/rails generate migration AddApiTokenToUsers api_token:string`
  - Add API token auth.
- `bin/rails generate migration AddIndexesToTasks`
  - Add performance indexes.
- `bin/rails generate rspec:install`
  - Add RSpec.
- `bundle exec sidekiq`
  - Run background jobs.
- `redis-server`
  - Run Redis for Sidekiq.

---

## Generators Used in TeamBoard

These are the types of generators already used in this repo and likely useful
for future additions.

- `bin/rails generate model Task title:string status:string due_date:date project:references user:references`
- `bin/rails generate model Comment body:text task:references user:references`
- `bin/rails generate model TaskAuditLog task:references user:references action:string details:text`
- `bin/rails generate migration AddSlugToProjects slug:string`
- `bin/rails generate migration AddApiTokenToUsers api_token:string`
- `bin/rails generate migration AddIndexesToTasks`
- `bin/rails generate rspec:install`

Tips:
- After generating a migration, open it and add `null: false`, defaults, and
  indexes as needed before running `db:migrate`.
- Use `bin/rails destroy <generator>` if you want to revert a generator.

---

## Devise and Pundit

- `bin/rails generate devise:install`
  - Adds Devise config/initializer.
- `bin/rails generate devise User`
  - Creates the Devise-enabled user model.

Useful Devise helpers:
- `current_user`, `user_signed_in?`, `before_action :authenticate_user!`

Useful Pundit helpers:
- `authorize @record`
- `policy_scope(Model)`

---

## Jobs and Sidekiq

- `redis-server`
  - Start Redis locally (required for Sidekiq).
- `bundle exec sidekiq`
  - Start the Sidekiq worker.
- `bin/rails jobs:work`
  - Alternative ActiveJob runner (not used when Sidekiq is configured).

Sidekiq UI:
- Visit `/sidekiq` as an admin user.

---

## API Usage

- Token auth header:
  - `Authorization: Token <user.api_token>`

Example curl:
- `curl -H "Authorization: Token <token>" http://localhost:3000/api/v1/projects`

---

## Testing

- `bundle exec rspec`
  - Run the full RSpec suite.
- `bundle exec rspec spec/models/task_spec.rb`
  - Run a single spec file.

---

## Debugging and Logging

- `tail -f log/development.log`
  - Stream development logs.
- `bin/rails routes | grep projects`
  - Find routes matching a pattern.

---

## Performance and Caching

- Watch Bullet alerts in development when N+1 queries appear.
- Use `includes` in controllers when views need related data.
- Use `Rails.cache.fetch` for expensive or repeated queries.

---

## Common Maintenance Tasks

- `bin/rails db:migrate:status`
  - Check migration status.
- `bin/rails db:version`
  - Show current schema version.
- `bin/rails notes`
  - Show TODO/FIXME in code.

---

## Git Workflow (per phase)

- `git status -sb`
  - Quick status with branch.
- `git add -A`
  - Stage all changes.
- `git commit -m "feat: phase X ..."`
  - Commit with a phase-specific message.

