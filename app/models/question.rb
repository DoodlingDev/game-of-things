class Question < ApplicationRecord
  has_many :rounds

  validates :body, presence: true
end
