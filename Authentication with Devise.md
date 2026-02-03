# Devise Authentication

Commit: `b390b0ef46f634620d7ca2ebe528be8e3de02dbb`  
Message: `feat: Authentication With Devise`

This commit integrates Devise for user authentication and wires a basic
dashboard/home flow into the app. Below is a detailed breakdown of what
changed and why it matters.

## 1) Dependency changes

**Files:** `Gemfile`, `Gemfile.lock`

- Adds the `devise` gem to the application dependencies.
- Pulls in Devise runtime dependencies (`bcrypt`, `warden`, `responders`,
  `orm_adapter`) in `Gemfile.lock`.

**Impact:** Enables Devise's authentication stack and password hashing.

## 2) Devise configuration

**File:** `config/initializers/devise.rb`

- Adds the standard Devise initializer with default settings.
- Sets `config.mailer_sender` placeholder, password length, regex, and session
  storage defaults.
- Uses new Turbo-compatible response statuses:
  - `config.responder.error_status = :unprocessable_content`
  - `config.responder.redirect_status = :see_other`

**Impact:** Establishes global authentication behavior and defaults for the app.

## 3) User model

**File:** `app/models/user.rb`

- Adds a `User` model configured with Devise modules:
  - `:database_authenticatable`
  - `:registerable`
  - `:recoverable`
  - `:rememberable`
  - `:validatable`

**Impact:** Enables sign up, sign in, password reset, remember-me, and basic
email/password validation for users.

## 4) Routes

**File:** `config/routes.rb`

- Adds `devise_for :users` to generate all Devise routes.
- Sets the app root to `dashboard#index`.
- Adds a direct `get "dashboard/index"` route.

**Impact:** Exposes authentication routes and points `/` to the dashboard page.

## 5) Controllers and views

**Files:**
- `app/controllers/dashboard_controller.rb`
- `app/controllers/home_controller.rb`
- `app/views/dashboard/index.html.erb`
- `app/views/home/index.html.erb`
- `app/views/layouts/application.html.erb`

Changes:

- `DashboardController` is added with `before_action :authenticate_user!`,
  requiring a signed-in user to access the dashboard.
- `HomeController` is added with a basic `index` action.
- Basic placeholder views are added for `home#index` and `dashboard#index`.
- The application layout now shows:
  - "Sign Up" and "Login" links when signed out.
  - "Logged in as ..." and "Logout" when signed in.
  - Flash `notice` and `alert` messages at the bottom of the layout.

**Impact:** Provides visible auth navigation and a protected dashboard page.

## 6) Database schema and migration

**Files:**
- `db/migrate/20260203072132_devise_create_users.rb`
- `db/schema.rb`

Changes:

- Adds a users table with:
  - `email`, `encrypted_password`
  - password reset fields
  - remember-me timestamp
  - indexes for email and reset token
- Updates schema snapshot to include `users`.

**Impact:** Persists users and supports Devise features.

## 7) Tests and fixtures

**Files:**
- `test/controllers/dashboard_controller_test.rb`
- `test/controllers/home_controller_test.rb`
- `test/models/user_test.rb`
- `test/fixtures/users.yml`

Changes:

- Adds basic controller tests for `home#index` and `dashboard#index`.
- Adds a `User` test stub and an empty fixture file.

**Impact:** Establishes initial test scaffolding for the new MVC pieces.

## Quick Summary of the Feature

This commit boots Devise authentication end-to-end:
- Adds authentication routes and a `User` model.
- Creates a `users` table in the database.
- Protects the dashboard behind login.
- Adds layout links for sign up, login, and logout.
