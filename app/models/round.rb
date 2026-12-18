class Round < ApplicationRecord
  belongs_to :game
  belongs_to :question
  belongs_to :guesser, class_name: "Player"
  # Guesses must go before answers: guesses.answer_id references answers.
  has_many :guesses, dependent: :destroy
  has_many :answers, dependent: :destroy

  enum :status, { answering: "answering", guessing: "guessing", complete: "complete" }

  validates :round_number, presence: true, uniqueness: { scope: :game_id }

  def expected_players
    game.players.where.not(id: guesser_id).order(:id)
  end

  def answer!(player, body)
    raise ArgumentError, "round is not accepting answers" unless answering?
    raise ArgumentError, "the guesser does not answer" if player.id == guesser_id
    raise ArgumentError, "you already answered" if answers.exists?(player: player)

    answer = answers.create!(player: player, body: body)
    maybe_advance_to_guessing!
    answer
  end

  def skip!(player)
    raise ArgumentError, "round is not accepting answers" unless answering?
    raise ArgumentError, "that player already answered" if answers.exists?(player: player)

    answers.create!(player: player, body: nil, skipped: true)
    maybe_advance_to_guessing!
  end

  # Skips everyone who hasn't answered yet, advancing the round to
  # guessing. One host action, so the board never reveals who has or
  # hasn't answered via per-player buttons appearing and disappearing.
  def skip_unanswered!
    raise ArgumentError, "round is not accepting answers" unless answering?

    (expected_players.to_a - answers.map(&:player)).each do |player|
      skip!(player)
    end
  end

  def submit_guesses!(assignments)
    raise ArgumentError, "round is not being guessed" unless guessing?

    assignments.each do |answer_id, player_id|
      next if player_id.blank?

      answer = answers.find(answer_id)
      next if answer.solved?

      correct = answer.player_id == player_id.to_i
      guesses.create!(answer: answer, guessed_player_id: player_id, correct: correct)
      answer.update!(solved_at: Time.current) if correct
    end

    answers.update_all(tentative_player_id: nil)
    maybe_complete!
  end

  def unsolved_answers
    answers.where(skipped: false, solved_at: nil).order(:id)
  end

  # Order the guesser sees unsolved answers in: a shuffle seeded by the
  # round, stable across re-renders but unrelated to submission order,
  # so display order can't leak who wrote what.
  def shuffled_unsolved_answers
    answers.where(skipped: false, solved_at: nil).includes(:player).order(:id)
           .shuffle(random: Random.new(id))
  end

  def all_solved?
    answers.where(skipped: false).any? && unsolved_answers.empty?
  end

  def guessable_players
    Player.where(id: unsolved_answers.select(:player_id)).order(:id)
  end

  def stats
    answers.where(skipped: false).order(:id).map do |answer|
      {
        answer: answer,
        player: answer.player,
        attempts: answer.guesses.count
      }
    end
  end

  private

  def maybe_advance_to_guessing!
    return unless answers.count >= expected_players.count

    update!(status: :guessing)
  end

  def maybe_complete!
    return unless all_solved?

    update!(status: :complete)
    game.start_next_round! if game.playing?
  end
end
