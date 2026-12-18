# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_18_140439) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "answers", force: :cascade do |t|
    t.bigint "round_id", null: false
    t.bigint "player_id", null: false
    t.text "body"
    t.boolean "skipped", default: false, null: false
    t.datetime "solved_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "tentative_player_id"
    t.index ["player_id"], name: "index_answers_on_player_id"
    t.index ["round_id"], name: "index_answers_on_round_id"
    t.index ["tentative_player_id"], name: "index_answers_on_tentative_player_id"
  end

  create_table "games", force: :cascade do |t|
    t.string "name"
    t.string "code", null: false
    t.string "status", default: "lobby", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_games_on_code", unique: true
  end

  create_table "guesses", force: :cascade do |t|
    t.bigint "round_id", null: false
    t.bigint "answer_id", null: false
    t.bigint "guessed_player_id", null: false
    t.boolean "correct", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["answer_id"], name: "index_guesses_on_answer_id"
    t.index ["guessed_player_id"], name: "index_guesses_on_guessed_player_id"
    t.index ["round_id"], name: "index_guesses_on_round_id"
  end

  create_table "players", force: :cascade do |t|
    t.bigint "game_id", null: false
    t.string "name", null: false
    t.string "token", null: false
    t.boolean "host", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["game_id"], name: "index_players_on_game_id"
    t.index ["token"], name: "index_players_on_token", unique: true
  end

  create_table "questions", force: :cascade do |t|
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "rounds", force: :cascade do |t|
    t.bigint "game_id", null: false
    t.bigint "question_id", null: false
    t.bigint "guesser_id", null: false
    t.integer "round_number", null: false
    t.string "status", default: "answering", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["game_id"], name: "index_rounds_on_game_id"
    t.index ["guesser_id"], name: "index_rounds_on_guesser_id"
    t.index ["question_id"], name: "index_rounds_on_question_id"
  end

  add_foreign_key "answers", "players"
  add_foreign_key "answers", "players", column: "tentative_player_id"
  add_foreign_key "answers", "rounds"
  add_foreign_key "guesses", "answers"
  add_foreign_key "guesses", "players", column: "guessed_player_id"
  add_foreign_key "guesses", "rounds"
  add_foreign_key "players", "games"
  add_foreign_key "rounds", "games"
  add_foreign_key "rounds", "players", column: "guesser_id"
  add_foreign_key "rounds", "questions"
end
