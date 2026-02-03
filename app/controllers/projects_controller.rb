class ProjectsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_project, only: %i[show edit update destroy]

  def index
    @projects = policy_scope(Project)
  end

  def show
    authorize @project
    @tasks = policy_scope(Task).where(project: @project).includes(:user, :comments)
  end

  def new
    @project = current_user.projects.new
    authorize @project
  end

  def create
    result = CreateProjectWithDefaultTasks.call(user: current_user, params: project_params)
    @project = result.value
    authorize @project

    if result.success?
      redirect_to @project, notice: "Project created"
    else
      flash.now[:alert] = result.errors.join(", ")
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    authorize @project
  end

  def update
    authorize @project

    if @project.update(project_params)
      redirect_to @project, notice: "Project updated"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    authorize @project
    @project.destroy
    redirect_to projects_path, notice: "Project deleted"
  end

  private

  def set_project
    @project = Project.find(params[:id])
  end

  def project_params
    params.require(:project).permit(:name, :description)
  end
end
