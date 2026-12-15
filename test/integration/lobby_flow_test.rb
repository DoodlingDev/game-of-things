require "test_helper"

class LobbyFlowTest < ActionDispatch::IntegrationTest
  test "host creates a game and lands on the lobby" do
    post games_path, params: { game_name: "Friday crew", player_name: "Ada" }

    game = Game.last
    assert_redirected_to game_path(game.code)

    follow_redirect!
    assert_select "body", text: /Friday crew/
    assert_select "body", text: /Ada/
  end

  test "a player joins with the game code and sees the lobby" do
    game = Game.create!(name: "Friday crew")
    game.join("Ada")

    post join_game_path(game.code), params: { player_name: "Grace" }

    assert_redirected_to game_path(game.code)
    follow_redirect!
    assert_select "body", text: /Grace/
    assert_select "body", text: /Ada/
  end

  test "joining with a name already in the game reclaims that seat" do
    game = Game.create!(name: "Friday crew")
    ada = game.join("Ada")

    post join_game_path(game.code), params: { player_name: "ada" }

    assert_redirected_to game_path(game.code)
    assert_equal ada.token, cookies[:player_token]
    assert_equal 1, game.players.count
  end

  test "joining with a blank name is rejected" do
    game = Game.create!(name: "Friday crew")

    post join_game_path(game.code), params: { player_name: "" }

    assert_redirected_to game_path(game.code)
    follow_redirect!
    assert_select "body", text: /name/i
    assert_equal 0, game.players.count
  end

  test "the lobby shows a shareable join link" do
    game = Game.create!(name: "Friday crew")
    ada = game.join("Ada")

    cookies[:player_token] = ada.token
    get game_path(game.code)

    assert_select "body", text: /#{game.code}/
  end

  test "host starts the game and everyone sees the question and the guesser" do
    game = Game.create!(name: "Friday crew")
    ada = game.join("Ada")
    grace = game.join("Grace")
    Question.create!(body: "Who is most likely to text and drive?")

    cookies[:player_token] = ada.token
    post start_game_path(game.code), params: { guesser_id: grace.id }

    round = game.reload.current_round
    assert_equal grace, round.guesser
    assert_equal "answering", round.status

    cookies[:player_token] = grace.token
    get game_path(game.code)
    assert_select "body", text: /Who is most likely to text and drive\?/
    assert_select "body", text: /Grace/
  end

  test "a non-host cannot start the game" do
    game = Game.create!(name: "Friday crew")
    game.join("Grace")
    ada = game.join("Ada")

    cookies[:player_token] = ada.token
    post start_game_path(game.code)

    assert game.reload.lobby?
  end
end
