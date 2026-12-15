class Game < ApplicationRecord
  # Rounds must go before players: rounds.guesser_id references players.
  has_many :rounds, dependent: :destroy
  has_many :players, dependent: :destroy

  enum :status, { lobby: "lobby", playing: "playing", finished: "finished" }

  before_validation :assign_code, on: :create

  validates :name, presence: true
  validates :code, presence: true, uniqueness: true

  def join(name)
    transaction do
      player = players.create!(name: name, token: SecureRandom.urlsafe_base64(24), host: players.empty?)
      player
    end
  end

  def start!(guesser:)
    raise ArgumentError, "a game needs at least two players" if players.count < 2

    update!(status: :playing)
    rounds.create!(
      round_number: 1,
      question: unused_question,
      guesser: guesser
    )
  end

  def current_round
    rounds.order(:round_number).last
  end

  def start_next_round!
    raise ArgumentError, "game is not playing" unless playing?

    guesser = next_guesser(current_round.guesser)
    rounds.create!(
      round_number: rounds.maximum(:round_number) + 1,
      question: unused_question,
      guesser: guesser
    )
  end

  def next_guesser(player)
    ordered = players.order(:id).to_a
    index = ordered.index { |p| p.id == player.id }
    ordered[(index + 1) % ordered.size]
  end

  def unused_question
    used_ids = Round.where(game: self).select(:question_id)
    pool = Question.where.not(id: used_ids)
    pool = Question.all if pool.empty?
    pool.order(Arel.sql("RANDOM()")).first
  end

  private

  def assign_code
    self.code ||= SecureRandom.alphanumeric(6).downcase
  end
end
