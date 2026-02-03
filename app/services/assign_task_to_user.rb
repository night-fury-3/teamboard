class AssignTaskToUser
  def self.call(task:, assignee:, actor:)
    new(task: task, assignee: assignee, actor: actor).call
  end

  def initialize(task:, assignee:, actor:)
    @task = task
    @assignee = assignee
    @actor = actor
  end

  def call
    task.user = assignee
    return ServiceResult.failure(task.errors.full_messages, value: task) unless task.save

    task.comments.create!(user: actor, body: "Assigned to #{assignee.email}")
    TaskAssignmentNotificationJob.perform_later(task.id)

    ServiceResult.success(task)
  end

  private

  attr_reader :task, :assignee, :actor
end
