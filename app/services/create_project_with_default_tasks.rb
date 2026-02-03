class CreateProjectWithDefaultTasks
  DEFAULT_TASK_TITLES = ["Kickoff", "Requirements", "First delivery"].freeze

  def self.call(user:, params:)
    new(user: user, params: params).call
  end

  def initialize(user:, params:)
    @user = user
    @params = params
  end

  def call
    project = user.projects.new(params)
    errors = []

    ActiveRecord::Base.transaction do
      unless project.save
        errors = project.errors.full_messages
        raise ActiveRecord::Rollback
      end

      DEFAULT_TASK_TITLES.each do |title|
        task = project.tasks.new(title: title, status: "open", user: user)
        unless task.save
          errors = task.errors.full_messages
          raise ActiveRecord::Rollback
        end

        task.comments.create!(user: user, body: "Task created via project setup")
      end
    end

    return ServiceResult.failure(errors, value: project) if errors.any?

    ServiceResult.success(project)
  end

  private

  attr_reader :user, :params
end
