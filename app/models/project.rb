class Project < ApplicationRecord
  belongs_to :user
  has_many :tasks, dependent: :destroy
  has_many :comments, through: :tasks

  validates :name, presence: true, length: { maximum: 120 }
  validates :description, length: { maximum: 1000 }
end
