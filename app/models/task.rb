class Task < ApplicationRecord
  belongs_to :project
  belongs_to :user

  has_many :comments, dependent: :destroy

  STATUSES = %w[open in_progress blocked done].freeze

  validates :title, presence: true, length: { maximum: 120 }
  validates :status, presence: true, inclusion: { in: STATUSES }

  before_validation :normalize_title
  after_create :add_system_comment

  private

  def normalize_title
    self.title = title.to_s.strip.squish
  end

  def add_system_comment
    comments.create!(user: user, body: "Task created")
  end
end
