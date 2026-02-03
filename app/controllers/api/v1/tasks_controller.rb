module Api
  module V1
    class TasksController < BaseController
      before_action :set_project, only: %i[index create]

      def index
        authorize @project, :show?
        tasks = policy_scope(Task).where(project: @project).includes(:user)
        tasks = tasks.by_status(params[:status]) if params[:status].present?
        tasks = tasks.page(params[:page]).per(per_page)

        render json: TaskBlueprint.render(
          tasks,
          view: :summary,
          root: :tasks,
          meta: pagination_meta(tasks)
        )
      end

      def show
        task = Task.includes(:comments).find(params[:id])
        authorize task

        render json: TaskBlueprint.render(task, view: :detail)
      end

      def create
        task = @project.tasks.new(task_params)
        authorize task

        result = AssignTaskToUser.call(task: task, assignee: current_api_user, actor: current_api_user)

        if result.success?
          render json: TaskBlueprint.render(task, view: :detail), status: :created
        else
          render json: { errors: result.errors }, status: :unprocessable_entity
        end
      end

      def update
        task = Task.find(params[:id])
        authorize task

        if task.update(task_params)
          render json: TaskBlueprint.render(task, view: :detail)
        else
          render json: { errors: task.errors.full_messages }, status: :unprocessable_entity
        end
      end

      def destroy
        task = Task.find(params[:id])
        authorize task

        task.destroy
        head :no_content
      end

      private

      def set_project
        @project = Project.find(params[:project_id])
      end

      def task_params
        params.require(:task).permit(:title, :status, :due_date)
      end
    end
  end
end
