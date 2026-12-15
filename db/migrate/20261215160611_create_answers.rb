class CreateAnswers < ActiveRecord::Migration[8.1]
  def change
    create_table :answers do |t|
      t.references :round, null: false, foreign_key: true
      t.references :player, null: false, foreign_key: true
      t.text :body
      t.boolean :skipped, null: false, default: false
      t.datetime :solved_at

      t.timestamps
    end
  end
end
