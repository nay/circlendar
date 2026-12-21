class Comment < ApplicationRecord
  belongs_to :event
  belongs_to :member

  validates :body, presence: true

  scope :chronological, -> { order(:created_at, :id) }
end
