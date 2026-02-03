class CommentBlueprint < Blueprinter::Base
  identifier :id

  fields :body, :user_id, :task_id, :created_at
end
