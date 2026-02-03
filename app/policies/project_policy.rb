class ProjectPolicy < ApplicationPolicy
  def index?
    true
  end

  def show?
    user.admin? || record.user_id == user.id
  end

  def create?
    user.admin? || user.manager? || user.member?
  end

  def new?
    create?
  end

  def update?
    user.admin? || record.user_id == user.id
  end

  def edit?
    update?
  end

  def destroy?
    user.admin? || record.user_id == user.id
  end

  class Scope < Scope
    def resolve
      return scope.all if user.admin?
      scope.where(user_id: user.id)
    end
  end
end
