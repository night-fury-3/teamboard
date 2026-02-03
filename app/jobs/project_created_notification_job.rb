class ProjectCreatedNotificationJob < ApplicationJob
  queue_as :default

  def perform(project_id)
    project = Project.find_by(id: project_id)
    return unless project

    Rails.logger.info("Project created: #{project.id} - #{project.name}")
  end
end
