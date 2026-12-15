class Player < ApplicationRecord
  belongs_to :game

  validates :name, presence: true, uniqueness: { scope: :game_id, case_sensitive: false }
  validates :token, presence: true, uniqueness: true
end
