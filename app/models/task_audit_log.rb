class TaskAuditLog < ApplicationRecord
  belongs_to :task
  belongs_to :user

  validates :action, presence: true, length: { maximum: 100 }
  validates :details, length: { maximum: 2000 }
end
