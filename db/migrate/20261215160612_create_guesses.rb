class CreateGuesses < ActiveRecord::Migration[8.1]
  def change
    create_table :guesses do |t|
      t.references :round, null: false, foreign_key: true
      t.references :answer, null: false, foreign_key: true
      t.references :guessed_player, null: false, foreign_key: { to_table: :players }
      t.boolean :correct, null: false

      t.timestamps
    end
  end
end
