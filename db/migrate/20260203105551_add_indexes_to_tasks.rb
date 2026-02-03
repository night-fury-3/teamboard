class AddIndexesToTasks < ActiveRecord::Migration[8.1]
  def change
    add_index :tasks, :status
    add_index :tasks, :due_date
    add_index :tasks, %i[project_id status]
  end
end
