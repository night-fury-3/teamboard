class CloseTaskWorkflow
  def self.call(task:, actor:)
    new(task: task, actor: actor).call
  end

  def initialize(task:, actor:)
    @task = task
    @actor = actor
  end

  def call
    policy = TaskPolicy.new(actor, task)
    return ServiceResult.failure("Not authorized to close task", value: task) unless policy.update?

    task.status = "done"
    return ServiceResult.failure(task.errors.full_messages, value: task) unless task.save

    TaskAuditLog.create!(
      task: task,
      user: actor,
      action: "close",
      details: "Task marked as done by #{actor.email}"
    )

    ServiceResult.success(task)
  end

  private

  attr_reader :task, :actor
end
