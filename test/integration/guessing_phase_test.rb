require "test_helper"

class GuessingPhaseTest < ActionDispatch::IntegrationTest
  test "the guesser sees the answers but not the authors" do
    game, ada, grace, lin, round = guessing_round

    cookies[:player_token] = ada.token
    get game_path(game.code)

    assert_select "body", text: /definitely not me/
    assert_select "body", text: /zebra sandwich/
    refute_select ".guess-row blockquote", text: /Grace/
    refute_select ".guess-row blockquote", text: /Lin/
    assert_equal 2, round.unsolved_answers.count

    # Rows are shown in the shuffled order, not submission order
    displayed = response.body.scan(/name="assignments\[(\d+)\]"/).flatten
    assert_equal round.shuffled_unsolved_answers.map(&:id).map(&:to_s), displayed
  end

  test "other players watch the answers and the guesser's picks, not the authors" do
    game, ada, grace, lin, round = guessing_round
    grace_answer = round.answers.find_by(player: grace)

    cookies[:player_token] = lin.token
    get game_path(game.code)

    assert_select "body", text: /definitely not me/
    assert_select "body", text: /zebra sandwich/
    assert_select ".watch-list p", count: 0, visible: :all

    cookies[:player_token] = ada.token
    post tentative_guess_game_path(game.code), params: { answer_id: grace_answer.id, player_id: grace.id }

    cookies[:player_token] = lin.token
    get game_path(game.code)
    assert_select "body", text: /Ada thinks Grace gave this response/
  end

  test "tentative picks are cleared when guesses are submitted" do
    game, ada, grace, lin, round = guessing_round
    grace_answer = round.answers.find_by(player: grace)
    lin_answer = round.answers.find_by(player: lin)

    cookies[:player_token] = ada.token
    post tentative_guess_game_path(game.code), params: { answer_id: lin_answer.id, player_id: lin.id }
    post guess_game_path(game.code), params: { assignments: { grace_answer.id => grace.id } }

    cookies[:player_token] = lin.token
    get game_path(game.code)

    assert_select "body", text: /definitely not me/
    assert_select ".watch-list p", count: 0, visible: :all
  end

  test "a correct guess reveals the answer and author to everyone" do
    game, ada, grace, lin, round = guessing_round

    cookies[:player_token] = ada.token
    post guess_game_path(game.code), params: { assignments: { round.answers.find_by(player: grace).id => grace.id } }

    assert round.answers.find_by(player: grace).reload.solved?

    cookies[:player_token] = lin.token
    get game_path(game.code)
    assert_select "body", text: /definitely not me/
    assert_select ".revealed", text: /Grace/
  end

  test "a wrong guess bounces back and is recorded as an attempt" do
    game, ada, grace, lin, round = guessing_round
    grace_answer = round.answers.find_by(player: grace)

    cookies[:player_token] = ada.token
    post guess_game_path(game.code), params: { assignments: { grace_answer.id => lin.id } }

    assert_not grace_answer.reload.solved?
    assert_equal 1, grace_answer.guesses.count

    get game_path(game.code)
    assert_select ".guess-row", minimum: 1
    assert_select "body", text: /Who wrote each answer\?/
  end

  test "solving everything completes the round and starts the next one with the next guesser" do
    game, ada, grace, lin, round = guessing_round
    grace_answer = round.answers.find_by(player: grace)
    lin_answer = round.answers.find_by(player: lin)

    cookies[:player_token] = ada.token
    post guess_game_path(game.code), params: { assignments: { grace_answer.id => lin.id } }
    post guess_game_path(game.code), params: { assignments: { grace_answer.id => grace.id } }
    post guess_game_path(game.code), params: { assignments: { lin_answer.id => lin.id } }

    assert_equal "complete", round.reload.status
    assert_equal 2, game.rounds.count

    next_round = game.reload.current_round
    assert_equal grace, next_round.guesser
    assert_equal 2, next_round.round_number
  end

  test "only the guesser can submit guesses" do
    game, _ada, grace, _lin, round = guessing_round

    cookies[:player_token] = grace.token
    post guess_game_path(game.code), params: { assignments: {} }

    assert_equal 0, round.guesses.count
  end

  test "the host can end the game and everyone sees the stats" do
    game, ada, grace, lin, round = guessing_round
    grace_answer = round.answers.find_by(player: grace)
    lin_answer = round.answers.find_by(player: lin)

    cookies[:player_token] = ada.token
    post guess_game_path(game.code), params: { assignments: { grace_answer.id => lin.id } }
    post guess_game_path(game.code), params: { assignments: { grace_answer.id => grace.id, lin_answer.id => lin.id } }
    post end_game_game_path(game.code)

    assert game.reload.finished?

    cookies[:player_token] = lin.token
    get game_path(game.code)
    assert_select "body", text: /Final stats/
    assert_select "body", text: /solved in 2 guesses/
  end

  test "only the host sees the end game button" do
    game, ada, grace, _lin, _round = guessing_round

    cookies[:player_token] = grace.token
    get game_path(game.code)
    refute_select "form.button_to[action=?]", end_game_game_path(game.code)

    cookies[:player_token] = ada.token
    get game_path(game.code)
    assert_select "form.button_to[action=?]", end_game_game_path(game.code)
  end

  private

  def guessing_round
    game = Game.create!(name: "Friday crew")
    ada = game.join("Ada")
    grace = game.join("Grace")
    lin = game.join("Lin")
    Question.create!(body: "Who is most likely to text and drive?")
    round = game.start!(guesser: ada)
    round.answer!(grace, "definitely not me")
    round.answer!(lin, "zebra sandwich")
    [game, ada, grace, lin, round]
  end
end
