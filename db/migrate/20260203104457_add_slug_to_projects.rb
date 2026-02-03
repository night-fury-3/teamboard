class AddSlugToProjects < ActiveRecord::Migration[8.1]
  class Project < ApplicationRecord
  end

  def up
    add_column :projects, :slug, :string
    add_index :projects, :slug, unique: true

    Project.reset_column_information
    Project.find_each do |project|
      base = project.name.to_s.parameterize
      base = "project-#{project.id}" if base.blank?
      project.update_columns(slug: base)
    end

    change_column_null :projects, :slug, false
  end

  def down
    remove_index :projects, :slug
    remove_column :projects, :slug
  end
end
