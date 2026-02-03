class TaskAssignmentNotificationJob < ApplicationJob
  queue_as :mailers

  def perform(task_id)
    task = Task.includes(:user).find_by(id: task_id)
    return unless task

    TaskMailer.with(task: task).assignment_email.deliver_now
  end
end
