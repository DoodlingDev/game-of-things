class Answer < ApplicationRecord
  belongs_to :round
  belongs_to :player
  # The player the guesser is *tentatively* picking for this answer while
  # they choose; broadcast live, cleared when guesses are submitted.
  belongs_to :tentative_player, class_name: "Player", optional: true
  has_many :guesses, dependent: :destroy

  validates :body, presence: true, unless: :skipped

  def solved?
    solved_at.present?
  end
end
