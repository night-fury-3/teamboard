class TasksController < ApplicationController
  before_action :authenticate_user!
  before_action :set_project, only: %i[index new create]
  before_action :set_task, only: %i[show edit update destroy]

  def index
    @tasks = policy_scope(Task).where(project: @project).includes(:user)
  end

  def show
    authorize @task
    @comments = @task.comments.includes(:user).order(created_at: :asc)
  end

  def new
    @task = @project.tasks.new
    authorize @task
  end

  def create
    @task = @project.tasks.new(task_params)
    @task.user = current_user
    authorize @task

    if @task.save
      TaskAssignmentNotificationJob.perform_later(@task.id)
      redirect_to @task, notice: "Task created"
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    authorize @task
  end

  def update
    authorize @task

    if @task.update(task_params)
      redirect_to @task, notice: "Task updated"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    authorize @task
    @task.destroy
    redirect_to project_tasks_path(@task.project), notice: "Task deleted"
  end

  private

  def set_project
    @project = Project.find(params[:project_id])
  end

  def set_task
    @task = Task.find(params[:id])
  end

  def task_params
    params.require(:task).permit(:title, :status, :due_date)
  end
end
