class Task < ApplicationRecord
  belongs_to :project
  belongs_to :user

  has_many :comments, dependent: :destroy

  STATUSES = %w[open in_progress blocked done].freeze

  validates :title, presence: true, length: { maximum: 120 }
  validates :status, presence: true, inclusion: { in: STATUSES }
end
