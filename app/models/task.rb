class Task < ApplicationRecord
  belongs_to :project
  belongs_to :user

  has_many :comments, dependent: :destroy
  has_many :task_audit_logs, dependent: :destroy

  STATUSES = %w[open in_progress blocked done].freeze

  validates :title, presence: true, length: { maximum: 120 }
  validates :status, presence: true, inclusion: { in: STATUSES }

  before_validation :normalize_title

  scope :overdue, -> { where("due_date < ? AND status != ?", Date.current, "done") }
  scope :open, -> { where(status: %w[open in_progress blocked]) }
  scope :by_status, ->(status) { where(status: status) }

  private

  def normalize_title
    self.title = title.to_s.strip.squish
  end
end
