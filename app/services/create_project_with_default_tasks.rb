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
    return ServiceResult.failure(project.errors.full_messages, value: project) unless project.save

    DEFAULT_TASK_TITLES.each do |title|
      task = project.tasks.new(title: title, status: "open", user: user)
      return ServiceResult.failure(task.errors.full_messages, value: project) unless task.save

      task.comments.create!(user: user, body: "Task created via project setup")
    end

    ServiceResult.success(project)
  end

  private

  attr_reader :user, :params
end
