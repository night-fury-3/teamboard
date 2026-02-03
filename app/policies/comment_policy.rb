class CommentPolicy < ApplicationPolicy
  def create?
    user.admin? || user.manager? || user.member?
  end

  def new?
    create?
  end

  def update?
    user.admin? || owns_comment? || owns_project?
  end

  def edit?
    update?
  end

  def destroy?
    user.admin? || owns_comment? || owns_project?
  end

  class Scope < Scope
    def resolve
      return scope.all if user.admin?

      scope.joins(task: :project)
           .where("comments.user_id = :id OR projects.user_id = :id", id: user.id)
    end
  end

  private

  def owns_comment?
    record.user_id == user.id
  end

  def owns_project?
    record.task.project.user_id == user.id
  end
end
