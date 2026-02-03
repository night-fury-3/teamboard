# Phase 11 - Deployment and Production Basics

This document explains the Phase 11 changes **line by line**.
Each file shows the key lines added or modified and what each line does.

> Feature summary: Tunes production configuration, enforces credentials,
> uses Sidekiq in production, and updates Puma settings for deployment.

---

## `config/environments/production.rb`

```ruby
config.require_master_key = true
```
- Ensures credentials are required in production.

```ruby
config.active_storage.service = ENV.fetch("ACTIVE_STORAGE_SERVICE", "local").to_sym
```
- Makes storage service configurable via environment variables.

```ruby
config.force_ssl = ENV["FORCE_SSL"] == "true"
```
- Enables SSL enforcement when configured.

```ruby
config.active_job.queue_adapter = :sidekiq
```
- Uses Sidekiq for production background jobs.

```ruby
config.action_mailer.default_url_options = {
  host: ENV.fetch("APP_HOST", "example.com")
}
```
- Sets mailer host via environment variable for deployment.

---

## `config/puma.rb`

```ruby
workers ENV.fetch("WEB_CONCURRENCY", 1)
preload_app!
```
- Enables multi-worker Puma setups and preloads the app for memory efficiency.

```ruby
# (Removed) plugin :solid_queue if ENV["SOLID_QUEUE_IN_PUMA"]
```
- Removes Solid Queue supervision in favor of Sidekiq.

