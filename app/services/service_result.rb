class ServiceResult
  attr_reader :value, :errors

  def initialize(success:, value: nil, errors: [])
    @success = success
    @value = value
    @errors = Array(errors)
  end

  def self.success(value = nil)
    new(success: true, value: value)
  end

  def self.failure(errors, value: nil)
    new(success: false, value: value, errors: errors)
  end

  def success?
    @success
  end

  def failure?
    !@success
  end
end
