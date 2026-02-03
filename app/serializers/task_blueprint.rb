class TaskBlueprint < Blueprinter::Base
  identifier :id

  fields :title, :status, :due_date, :project_id, :user_id, :created_at, :updated_at

  view :summary do
    fields :title, :status, :due_date, :project_id, :user_id
  end

  view :detail do
    association :comments, blueprint: CommentBlueprint
  end
end
