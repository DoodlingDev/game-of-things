class CreateGames < ActiveRecord::Migration[8.1]
  def change
    create_table :games do |t|
      t.string :name
      t.string :code, null: false, index: { unique: true }
      t.string :status, null: false, default: "lobby"

      t.timestamps
    end
  end
end
