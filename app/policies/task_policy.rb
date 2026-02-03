class TaskPolicy < ApplicationPolicy
  def index?
    true
  end

  def show?
    user.admin? || owns_task? || owns_project?
  end

  def create?
    user.admin? || user.manager? || user.member?
  end

  def new?
    create?
  end

  def update?
    user.admin? || owns_task? || owns_project?
  end

  def edit?
    update?
  end

  def destroy?
    user.admin? || owns_task? || owns_project?
  end

  class Scope < Scope
    def resolve
      return scope.all if user.admin?

      scope.joins(:project)
           .where("tasks.user_id = :id OR projects.user_id = :id", id: user.id)
    end
  end

  private

  def owns_task?
    record.user_id == user.id
  end

  def owns_project?
    record.project.user_id == user.id
  end
end
