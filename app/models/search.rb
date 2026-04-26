class Search < ApplicationRecord
  validates :query, presence: true

  scope :recent, -> { order(created_at: :desc) }
end
