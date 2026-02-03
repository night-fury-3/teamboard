class ProjectBlueprint < Blueprinter::Base
  identifier :id

  fields :name, :description, :slug, :user_id, :created_at, :updated_at

  view :summary do
    fields :name, :slug
  end

  view :detail do
    association :tasks, blueprint: TaskBlueprint, view: :summary
  end
end
