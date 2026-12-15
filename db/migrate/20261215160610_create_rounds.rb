class CreateRounds < ActiveRecord::Migration[8.1]
  def change
    create_table :rounds do |t|
      t.references :game, null: false, foreign_key: true
      t.references :question, null: false, foreign_key: true
      t.references :guesser, null: false, foreign_key: { to_table: :players }
      t.integer :round_number, null: false
      t.string :status, null: false, default: "answering"

      t.timestamps
    end
  end
end
