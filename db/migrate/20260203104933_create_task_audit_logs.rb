class CreateTaskAuditLogs < ActiveRecord::Migration[8.1]
  def change
    create_table :task_audit_logs do |t|
      t.references :task, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :action, null: false
      t.text :details

      t.timestamps
    end
  end
end
