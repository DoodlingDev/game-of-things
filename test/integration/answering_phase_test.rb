require "test_helper"

class AnsweringPhaseTest < ActionDispatch::IntegrationTest
  test "an answerer submits their answer and sees a waiting message" do
    game, ada, grace, _lin, _round = started_game(guesser: "Ada")

    cookies[:player_token] = grace.token
    post answer_game_path(game.code), params: { body: "Grace obviously" }

    get game_path(game.code)
    assert_select "body", text: /Your answer is in/
  end

  test "everyone sees the answering progress" do
    game, _ada, grace, lin, _round = started_game(guesser: "Ada")

    cookies[:player_token] = grace.token
    post answer_game_path(game.code), params: { body: "Grace obviously" }

    cookies[:player_token] = lin.token
    get game_path(game.code)
    assert_select "body", text: /1 of 2 answered/
  end

  test "answers stay secret from other players and the guesser" do
    game, ada, grace, _lin, _round = started_game(guesser: "Ada")

    cookies[:player_token] = grace.token
    post answer_game_path(game.code), params: { body: "zebra sandwich" }

    cookies[:player_token] = ada.token
    get game_path(game.code)
    refute_select "body", text: /zebra sandwich/, visible: :all
  end

  test "the round moves to guessing when everyone has answered" do
    game, _ada, grace, lin, round = started_game(guesser: "Ada")

    cookies[:player_token] = grace.token
    post answer_game_path(game.code), params: { body: "one" }
    cookies[:player_token] = lin.token
    post answer_game_path(game.code), params: { body: "two" }

    assert_equal "guessing", round.reload.status

    cookies[:player_token] = grace.token
    get game_path(game.code)
    assert_select "body", text: /The guesser is working out/
  end

  test "the guesser cannot answer" do
    game, ada, _grace, _lin, round = started_game(guesser: "Ada")

    cookies[:player_token] = ada.token
    post answer_game_path(game.code), params: { body: "sneaky" }

    assert_equal 0, round.answers.count
  end

  test "a player cannot answer twice" do
    game, _ada, grace, _lin, round = started_game(guesser: "Ada")

    cookies[:player_token] = grace.token
    post answer_game_path(game.code), params: { body: "one" }
    post answer_game_path(game.code), params: { body: "two" }

    assert_equal 1, round.answers.reload.count
  end

  test "the host can skip straight to guessing, skipping everyone who has not answered" do
    game = Game.create!(name: "Friday crew")
    ada = game.join("Ada")
    grace = game.join("Grace")
    lin = game.join("Lin")
    cy = game.join("Cy")
    Question.create!(body: "Who is most likely to text and drive?")
    round = game.start!(guesser: ada)

    cookies[:player_token] = grace.token
    post answer_game_path(game.code), params: { body: "one" }

    cookies[:player_token] = ada.token
    post skip_game_path(game.code)

    assert_equal "guessing", round.reload.status
    assert_equal [ lin, cy ], round.answers.where(skipped: true).map(&:player)

    cookies[:player_token] = lin.token
    get game_path(game.code)
    assert_select "body", text: /skipped/i
  end

  test "only the host sees the single skip to guessing button" do
    game, ada, grace, _lin, _round = started_game(guesser: "Ada")

    cookies[:player_token] = ada.token
    get game_path(game.code)
    assert_select "form.button_to[action=?]", skip_game_path(game.code), count: 1
    assert_includes response.body, "Skip to guessing"

    cookies[:player_token] = grace.token
    get game_path(game.code)
    refute_select "form.button_to[action=?]", skip_game_path(game.code)
    refute_includes response.body, "Skip to guessing"
  end

  test "only the host can skip" do
    game, _ada, grace, _lin, round = started_game(guesser: "Ada")

    cookies[:player_token] = grace.token
    post skip_game_path(game.code)

    assert_equal 0, round.answers.reload.count
  end

  test "board updates are broadcast to every player" do
    game, ada, grace, _lin, _round = started_game(guesser: "Ada")

    payloads = capture_turbo_stream_broadcasts("board_#{ada.id}") do
      cookies[:player_token] = grace.token
      post answer_game_path(game.code), params: { body: "one" }
    end

    assert_equal 1, payloads.size
    stream = payloads.first
    assert_equal "replace", stream["action"]
    # Turbo 8 drops turbo-stream elements without an explicit target
    assert_equal "board_#{ada.id}", stream["target"]
    assert_includes stream.at("template").inner_html, "id=\"board_#{ada.id}\""
  end

  private

  def started_game(guesser:)
    game = Game.create!(name: "Friday crew")
    players = ["Ada", "Grace", "Lin"].map { |name| game.join(name) }
    Question.create!(body: "Who is most likely to text and drive?")
    guesser_player = players.find { |p| p.name == guesser }
    round = game.start!(guesser: guesser_player)
    [game, *players, round]
  end
end
