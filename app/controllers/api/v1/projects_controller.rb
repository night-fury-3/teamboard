module Api
  module V1
    class ProjectsController < BaseController
      def index
        projects = policy_scope(Project).order(created_at: :desc)
        projects = projects.page(params[:page]).per(per_page)

        render json: ProjectBlueprint.render(
          projects,
          view: :summary,
          root: :projects,
          meta: pagination_meta(projects)
        )
      end

      def show
        project = Project.includes(tasks: %i[user comments]).find(params[:id])
        authorize project

        render json: ProjectBlueprint.render(project, view: :detail)
      end

      def create
        project = current_api_user.projects.new(project_params)
        authorize project

        if project.save
          render json: ProjectBlueprint.render(project, view: :detail), status: :created
        else
          render json: { errors: project.errors.full_messages }, status: :unprocessable_entity
        end
      end

      def update
        project = Project.find(params[:id])
        authorize project

        if project.update(project_params)
          render json: ProjectBlueprint.render(project, view: :detail)
        else
          render json: { errors: project.errors.full_messages }, status: :unprocessable_entity
        end
      end

      def destroy
        project = Project.find(params[:id])
        authorize project

        project.destroy
        head :no_content
      end

      private

      def project_params
        params.require(:project).permit(:name, :description)
      end
    end
  end
end
