require "test_helper"

class GameFlowTest < ActiveSupport::TestCase
  test "joining a game creates a player with a unique token" do
    game = Game.create!(name: "Friday crew")

    ada = game.join("Ada")

    assert_equal "Ada", ada.name
    assert_not_nil ada.token
    assert_equal [ ada ], game.players.to_a
  end

  test "the first player to join becomes the host" do
    game = Game.create!(name: "Friday crew")

    ada = game.join("Ada")
    grace = game.join("Grace")

    assert ada.host
    assert_not grace.host
  end

  test "starting a game creates round one in the answering phase" do
    game = Game.create!(name: "Friday crew")
    ada = game.join("Ada")
    game.join("Grace")
    Question.create!(body: "Who is most likely to text and drive?")

    round = game.start!(guesser: ada)

    assert_equal 1, round.round_number
    assert_equal "answering", round.status
    assert_equal ada, round.guesser
    assert_equal Question.last, round.question
  end

  test "a round cannot start with fewer than two players" do
    game = Game.create!(name: "Solo")
    ada = game.join("Ada")
    Question.create!(body: "Who is most likely to text and drive?")

    assert_raises(ArgumentError) { game.start!(guesser: ada) }
  end

  test "each new round uses a question not yet used in the game" do
    game = Game.create!(name: "Friday crew")
    ada = game.join("Ada")
    game.join("Grace")
    q1 = Question.create!(body: "First?")

    grace = game.players.find_by(name: "Grace")
    round1 = game.start!(guesser: ada)
    assert_equal q1.id, round1.question_id

    q2 = Question.create!(body: "Second?")

    round1.answer!(grace, "someone")
    round1.submit_guesses!({ round1.answers.first.id => grace.id })

    round2 = game.current_round

    assert_equal 2, round2.round_number
    assert_equal q2.id, round2.question_id
  end

  test "destroying a mid-game game cleans up every related row" do
    game = Game.create!(name: "Friday crew")
    ada = game.join("Ada")
    grace = game.join("Grace")
    Question.create!(body: "Who is most likely to text and drive?")

    round = game.start!(guesser: ada)
    round.answer!(grace, "Grace was here")
    round.submit_guesses!({ round.answers.first.id => grace.id })

    game.destroy

    assert_equal 0, Game.where(id: game.id).count
    assert_equal 0, Player.where(game_id: game.id).count
    assert_equal 0, Round.where(game_id: game.id).count
    assert_equal 0, Answer.where(round_id: round.id).count
    assert_equal 0, Guess.where(round_id: round.id).count
  end
end
