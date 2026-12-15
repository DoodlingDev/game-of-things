class Guess < ApplicationRecord
  belongs_to :round
  belongs_to :answer
  belongs_to :guessed_player, class_name: "Player"
end
