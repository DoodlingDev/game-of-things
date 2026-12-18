class GamesController < ApplicationController
  before_action :set_game, except: [:create]
  before_action :require_host, only: [:start, :skip, :end_game]
  before_action :require_player, only: [:answer, :guess, :tentative_guess]

  def create
    @game = Game.create!(name: params[:game_name].presence || "Game of Things")
    @player = @game.join(params[:player_name])
    sign_in(@player)
    redirect_to game_path(@game.code)
  rescue ActiveRecord::RecordInvalid
    redirect_to root_path, alert: "Please fill in both fields."
  end

  def show
    @current_player = current_player_for(@game)
  end

  def join_by_code
    game = Game.find_by(code: params[:code].to_s.strip.downcase)

    if game
      redirect_to game_path(game.code)
    else
      redirect_to root_path, alert: "No game with that code."
    end
  end

  def join
    name = params[:player_name].to_s.strip

    if name.blank?
      redirect_to game_path(@game.code), alert: "Please enter your name."
      return
    end

    player = @game.players.find { |p| p.name.casecmp?(name) } || @game.join(name)
    sign_in(player)
    broadcast_game_update
    redirect_to game_path(@game.code)
  rescue ActiveRecord::RecordInvalid
    redirect_to game_path(@game.code), alert: "That name is already taken in this game."
  end

  def start
    guesser = params[:guesser_id].present? ? @game.players.find(params[:guesser_id]) : @game.players.first
    @game.start!(guesser: guesser)
    broadcast_game_update
    respond_with_board_update
  rescue ArgumentError => e
    redirect_to game_path(@game.code), alert: e.message
  end

  def answer
    round = @game.current_round
    round.answer!(current_player, params[:body].to_s)
    broadcast_game_update
    respond_with_board_update
  rescue ArgumentError => e
    redirect_to game_path(@game.code), alert: e.message
  end

  def skip
    @game.current_round.skip_unanswered!
    broadcast_game_update
    respond_with_board_update
  rescue ArgumentError => e
    redirect_to game_path(@game.code), alert: e.message
  end

  def guess
    round = @game.current_round
    raise ArgumentError, "Only the guesser can submit guesses." unless current_player.id == round.guesser_id

    round.submit_guesses!(params.require(:assignments).permit!)
    broadcast_game_update
    respond_with_board_update
  rescue ArgumentError => e
    redirect_to game_path(@game.code), alert: e.message
  end

  # Records a guesser's dropdown pick as it happens so every other
  # player can watch the guess take shape live. Submitting still
  # commits the picks through #guess.
  def tentative_guess
    round = @game.current_round
    raise ArgumentError, "Only the guesser can guess." unless current_player.id == round.guesser_id

    answer = round.answers.find_by(id: params[:answer_id])
    if answer && !answer.solved?
      player = @game.players.find_by(id: params[:player_id]) if params[:player_id].present?
      answer.update!(tentative_player: player)
      GameBroadcaster.broadcast(@game, except: current_player)
    end
    head :no_content
  rescue ArgumentError => e
    redirect_to game_path(@game.code), alert: e.message
  end

  def end_game
    @game.finished!
    broadcast_game_update
    respond_with_board_update
  end

  private

  # Turbo form submissions arrive as turbo_stream requests. Answering them
  # with an in-place board replace (instead of a 302 redirect) keeps the
  # acting tab on the same page: no body swap, so its Action Cable
  # subscription never churns and can't miss a broadcast mid-transition.
  # Plain (non-Turbo) submissions still get the redirect.
  def respond_with_board_update
    respond_to do |format|
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace(
          "board_#{current_player.id}",
          partial: "games/board",
          locals: { game: @game, viewer: current_player }
        )
      end
      format.html { redirect_to game_path(@game.code) }
    end
  end

  def set_game
    @game = Game.find_by!(code: params[:code])
  end

  def current_player
    @current_player ||= current_player_for(@game)
  end
  helper_method :current_player

  def current_player_for(game)
    return nil if cookies[:player_token].blank?

    game.players.find_by(token: cookies[:player_token])
  end

  def sign_in(player)
    cookies[:player_token] = { value: player.token, path: "/" }
  end

  def require_player
    redirect_to game_path(@game.code), alert: "You are not in this game." unless current_player
  end

  def require_host
    redirect_to game_path(@game.code), alert: "Only the host can do that." unless current_player&.host?
  end

  def broadcast_game_update
    # The acting player gets the same board in their turbo_stream response,
    # so skip them here to avoid a duplicate replacement on their tab.
    GameBroadcaster.broadcast(@game, except: current_player)
  end
end
