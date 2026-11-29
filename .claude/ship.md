# Shipping Viaggi

Extra steps for /ship in this project. Branch: `main`. Testers see whatever is
pushed, through the public site, so only push work that has been tried.

## Keep the shared data and the iOS engine in step

Only when the matching files changed:

- **Game data changed** (`src/data/*.js`): run `node tools/export-data.mjs` so
  `data/*.json` and the Swift package's copy are refreshed.
- **Game rules or data changed** (`src/engine/*.js` or `src/data/*.js`): run
  `node tools/make-fixtures.mjs`, then `swift test` inside `ios/ViaggiKit`.
  All Swift tests must pass. If they fail, stop and report which: the iOS
  engine no longer matches the web game and needs porting first. Do not push.
- **Journeys or rules changed** (`src/data/challenges.js`, `src/engine/*.js`):
  run `node tools/solve.mjs` and check every journey still reports a fastest
  route.

Changes only to the look and feel (`styles.css`, `src/main.js`, `index.html`)
need none of these.

## Live site

https://garycrook.github.io/Viaggi/ (GitHub Pages, from `main`). After pushing,
pick a file changed in this commit that the site serves (for example
`src/main.js`), fetch `https://garycrook.github.io/Viaggi/<file>?x=<n>` every
20 seconds for up to about 3 minutes until it contains a line from this change,
and report the result. Skip this when only notes, tools or iOS files changed.
