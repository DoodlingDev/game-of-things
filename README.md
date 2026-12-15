# The Game of Things

A real-time multiplayer party game for friends and coworkers. No accounts, no
downloads — just a game code and a browser.

## How to play

1. One person opens the app and creates a game (they become the **host**).
2. Everyone else joins with the six-character game code.
3. The host starts the game. Each round:
   - Everyone except the **guesser** anonymously answers a prompt.
   - The guesser assigns each answer to the player they think wrote it.
   - Correct guesses are revealed; wrong guesses bounce back and the guesser
     keeps trying until every answer is solved.
   - The guesser rotates each round. The game continues until the host ends it.
4. When the host ends the game, everyone sees the final stats: how many
   attempts each answer took.

Everything updates live — no refreshing. (Real-time via Turbo Streams over
Action Cable.)

## Running it locally

Requirements: Ruby (see `.ruby-version`), PostgreSQL, and Yarn/bun for the
CSS build.

```sh
bin/rails db:prepare   # create + migrate the database
bin/rails db:seed      # load the question library (250 questions)
bin/dev                # starts the server + CSS watcher (Procfile.dev)
```

Then open http://localhost:3000.

### CSS

Styles are hand-rolled plain CSS in `app/assets/stylesheets/application.postcss.css`,
compiled by `yarn build:css` into `app/assets/builds/application.css`.
`bin/dev` (and the test suite) rebuild it automatically; to build once by hand:

```sh
yarn build:css
```

## Tests

```sh
bin/rails test
```

Model tests cover the round state machine (answering → guessing → complete,
bounce-back on wrong guesses, guesser rotation). Integration tests cover the
full HTTP flow including Turbo Stream broadcasts.

## Notes

- Identity is a plain cookie; rejoining with the same name reclaims your seat
  (handy if you lose the cookie). Not secure by design — it's a toy app.
- Production uses the `postgresql` Action Cable adapter (see `config/cable.yml`);
  development uses `async`, which is single-process only. For multi-process
  dev/prod real-time, point `cable.yml` at a real adapter.