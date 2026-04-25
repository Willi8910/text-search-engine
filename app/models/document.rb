class Document < ApplicationRecord
  has_many :chunks, dependent: :destroy

  validates :title, presence: true
  validates :raw_content, presence: true

  scope :recent, -> { order(created_at: :desc) }
end
