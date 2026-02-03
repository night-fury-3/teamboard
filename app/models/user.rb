class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  has_secure_token :api_token
  
  has_many :projects, dependent: :destroy
  has_many :tasks, dependent: :destroy
  has_many :comments, dependent: :destroy
  has_many :task_audit_logs, dependent: :destroy
  
  ROLES = %w[admin manager member].freeze

  def admin?
    role == "admin"
  end

  def manager?
    role == "manager"
  end

  def member?
    role == "member" || role.blank?
  end

  before_validation :set_default_role, on: :create
  before_validation :normalize_email
  after_commit :enqueue_welcome_email, on: :create

  private
  def normalize_email
    self.email = email.to_s.strip.downcase
  end

  def set_default_role
    self.role ||= "member"
  end

  def enqueue_welcome_email
    WelcomeEmailJob.perform_later(id)
  end

end
