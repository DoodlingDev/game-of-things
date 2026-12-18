class AddTentativePlayerToAnswers < ActiveRecord::Migration[8.1]
  def change
    add_reference :answers, :tentative_player, null: true, foreign_key: { to_table: :players }
  end
end
