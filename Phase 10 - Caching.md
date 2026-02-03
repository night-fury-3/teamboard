# Phase 10 - Caching

This document explains the Phase 10 changes **line by line**.
Each file shows the key lines added or modified and what each line does.

> Feature summary: Adds cached task statistics and Russian-doll fragment
> caching on the project show page.

---

## `app/controllers/projects_controller.rb`

```ruby
@task_stats = Rails.cache.fetch(["project", @project.id, "task-stats", @project.updated_at]) do
  {
    open: @project.tasks.open.count,
    overdue: @project.tasks.overdue.count
  }
end
```
- Uses `Rails.cache.fetch` to cache task statistics.
- Cache key includes the project id and updated timestamp for invalidation.

---

## `app/views/projects/show.html.erb`

```erb
<% cache @project do %>
```
- Wraps the project page in a top-level cache block.

```erb
<h2>Task Stats</h2>
<p>Open tasks: <%= @task_stats[:open] %></p>
<p>Overdue tasks: <%= @task_stats[:overdue] %></p>
```
- Displays cached task statistics.

```erb
<% cache [@project, "tasks"] do %>
```
- Adds a nested cache for the task list (Russian-doll caching).

```erb
<% cache task do %>
  <li>
    <%= link_to task.title, task %>
    (<%= task.status %>) — owner: <%= task.user.email %>
  </li>
<% end %>
```
- Caches individual task rows for efficient updates.

```erb
<% end %>
```
- Ends the cache blocks and view content.

