require "test_helper"

class RoundGuessingTest < ActiveSupport::TestCase
  setup do
    @game = Game.create!(name: "Friday crew")
    @ada = @game.join("Ada")
    @grace = @game.join("Grace")
    @lin = @game.join("Lin")
    Question.create!(body: "Who is most likely to text and drive?")
    @round = @game.start!(guesser: @ada)
    @grace_answer = @round.answer!(@grace, "Grace obviously")
    @lin_answer = @round.answer!(@lin, "not me")
  end

  test "a round moves to guessing once every answerer has answered" do
    assert_equal "guessing", @round.reload.status
  end

  test "a correct guess solves the answer" do
    @round.submit_guesses!({ @grace_answer.id => @grace.id })

    assert @grace_answer.reload.solved?
    assert_equal "guessing", @round.reload.status
  end

  test "a wrong guess is recorded but does not solve the answer" do
    @round.submit_guesses!({ @grace_answer.id => @lin.id })

    assert_not @grace_answer.reload.solved?
    assert_equal 1, @grace_answer.guesses.count
    refute @grace_answer.guesses.last.correct
  end

  test "the round completes and the next round starts only when all answers are solved" do
    @round.submit_guesses!({ @grace_answer.id => @grace.id })
    @round.submit_guesses!({ @lin_answer.id => @lin.id })

    assert_equal "complete", @round.reload.status
    assert_equal 2, @game.rounds.count
    assert_equal @grace, @game.current_round.guesser
  end

  test "already-solved answers cannot be re-guessed" do
    @round.submit_guesses!({ @grace_answer.id => @grace.id })
    @round.submit_guesses!({ @grace_answer.id => @lin.id })

    assert_equal 1, @grace_answer.guesses.reload.count
  end

  test "a skipped player counts as answered and is not guessable" do
    game2 = Game.create!(name: "Other crew")
    sam = game2.join("Sam")
    bo = game2.join("Bo")
    cy = game2.join("Cy")
    Question.create!(body: "Who forgets their own birthday?")
    round = game2.start!(guesser: sam)
    round.answer!(bo, "Cy does")
    round.skip!(cy)

    assert_equal "guessing", round.reload.status
    assert_equal [ bo ], round.guessable_players
  end

  test "skip_unanswered! skips everyone who has not answered and moves to guessing" do
    game2 = Game.create!(name: "Other crew")
    sam = game2.join("Sam")
    bo = game2.join("Bo")
    cy = game2.join("Cy")
    Question.create!(body: "Who forgets their own birthday?")
    round = game2.start!(guesser: sam)
    round.answer!(bo, "Cy does")

    round.skip_unanswered!

    assert_equal "guessing", round.reload.status
    assert_equal [ cy ], round.answers.where(skipped: true).map(&:player)
    assert_equal [ bo ], round.guessable_players
  end

  test "the guesser sees unsolved answers in a stable shuffled order" do
    displayed = @round.shuffled_unsolved_answers.map(&:id)

    assert_equal @round.unsolved_answers.map(&:id).sort, displayed.sort
    assert_equal displayed, @round.reload.shuffled_unsolved_answers.map(&:id)
  end

  test "stats record the number of attempts per answer" do
    @round.submit_guesses!({ @grace_answer.id => @lin.id })
    @round.submit_guesses!({ @grace_answer.id => @grace.id })
    @round.submit_guesses!({ @lin_answer.id => @grace.id })
    @round.submit_guesses!({ @lin_answer.id => @lin.id })

    stats = @round.reload.stats
    assert_equal [ @grace, @lin ], stats.map { |s| s[:player] }
    assert_equal [ 2, 2 ], stats.map { |s| s[:attempts] }
  end
end
