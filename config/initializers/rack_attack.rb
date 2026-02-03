Rack::Attack.cache.store = ActiveSupport::Cache::MemoryStore.new

Rack::Attack.throttle("api/ip", limit: 100, period: 1.minute) do |req|
  req.ip if req.path.start_with?("/api/")
end

Rack::Attack.throttle("api/token", limit: 300, period: 5.minutes) do |req|
  next unless req.path.start_with?("/api/")

  token = req.get_header("HTTP_AUTHORIZATION").to_s.delete_prefix("Token ").strip
  token if token.present?
end
