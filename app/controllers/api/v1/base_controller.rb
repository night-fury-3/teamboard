module Api
  module V1
    class BaseController < ActionController::API
      include Pundit::Authorization

      before_action :authenticate_api_user

      rescue_from Pundit::NotAuthorizedError, with: :render_forbidden

      private

      def authenticate_api_user
        header = request.headers["Authorization"].to_s
        token = header.delete_prefix("Token ").strip
        @current_api_user = User.find_by(api_token: token)

        return if @current_api_user

        render json: { error: "Unauthorized" }, status: :unauthorized
      end

      def current_api_user
        @current_api_user
      end

      def pundit_user
        current_api_user
      end

      def render_forbidden
        render json: { error: "Forbidden" }, status: :forbidden
      end

      def per_page
        params.fetch(:per, 20).to_i.clamp(1, 100)
      end

      def pagination_meta(scope)
        {
          page: scope.current_page,
          per_page: scope.limit_value,
          total_pages: scope.total_pages,
          total_count: scope.total_count
        }
      end
    end
  end
end
