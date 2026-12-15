class GameBroadcaster
  # Sends every player a viewer-personalized board replace. `except` skips one
  # player — used for the player whose HTTP response already carries the same
  # update, so the acting tab never gets two replacements racing each other.
  def self.broadcast(game, except: nil)
    game = game.reload
    game.players.find_each do |player|
      next if except&.id == player.id

      Turbo::StreamsChannel.broadcast_replace_to(
        "board_#{player.id}",
        # Turbo 8 requires an explicit target on every turbo-stream action
        target: "board_#{player.id}",
        html: ApplicationController.render(
          partial: "games/board",
          locals: { game: game, viewer: player }
        )
      )
    end
  end
end
