class Answer < ApplicationRecord
  belongs_to :round
  belongs_to :player
  has_many :guesses, dependent: :destroy

  validates :body, presence: true, unless: :skipped

  def solved?
    solved_at.present?
  end
end
