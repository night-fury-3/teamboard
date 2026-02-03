class Project < ApplicationRecord
  belongs_to :user
  has_many :tasks, dependent: :destroy
  has_many :comments, through: :tasks

  validates :name, presence: true, length: { maximum: 120 }
  validates :description, length: { maximum: 1000 }
  validates :slug, presence: true, uniqueness: true

  before_validation :normalize_name
  before_validation :set_slug, on: :create
  after_commit :enqueue_project_created_notification, on: :create

  private

  def normalize_name
    self.name = name.to_s.strip.squish
  end

  def set_slug
    self.slug ||= name.to_s.parameterize
  end

  def enqueue_project_created_notification
    ProjectCreatedNotificationJob.perform_later(id)
  end
end
