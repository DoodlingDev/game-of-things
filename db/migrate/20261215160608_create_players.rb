class CreatePlayers < ActiveRecord::Migration[8.1]
  def change
    create_table :players do |t|
      t.references :game, null: false, foreign_key: true
      t.string :name, null: false
      t.string :token, null: false, index: { unique: true }
      t.boolean :host, null: false, default: false

      t.timestamps
    end
  end
end
