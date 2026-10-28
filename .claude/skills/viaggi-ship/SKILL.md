---
name: viaggi-ship
description: Check, commit and push the Viaggi project to GitHub (main), then confirm the public test site has updated. Use when Gary types /viaggi-ship or asks to "commit and push" or "ship it" in the Viaggi project.
---

# Ship Viaggi

Gary's routine for saving work: check it, commit it to `main`, push it to GitHub,
and confirm the public test site at https://garycrook.github.io/Viaggi/ shows it.
Testers see whatever is pushed, so only push work that has been tried.

Work in the repository root (the folder containing `PROJECT_NOTES.md`). Run the
steps in order and stop at the first failure.

## 1. See what has changed

- `git status --short` and `git diff --stat`.
- If there is nothing to commit and nothing unpushed (`git status -sb` shows no
  "ahead"), say so in one line and stop.
- If anything looks unintended (build folders, `.DS_Store`, files outside the
  project, secrets or keys), stop and ask before going further.

## 2. Keep the shared data and the iOS engine in step

Only when the matching files changed:

- **Game data changed** (`src/data/*.js`): run `node tools/export-data.mjs` so
  `data/*.json` and the Swift package's copy are refreshed.
- **Game rules or data changed** (`src/engine/*.js` or `src/data/*.js`): run
  `node tools/make-fixtures.mjs`, then `swift test` inside `ios/ViaggiKit`.
  The Swift tests must all pass. If they fail, stop and report which ones: the
  iOS engine no longer matches the web game and needs porting first. Do not push.
- **Journeys changed** (`src/data/challenges.js`) or rules changed: run
  `node tools/solve.mjs` and check every journey still reports a fastest route.

Skip this step for changes to the look and feel only (`styles.css`,
`src/main.js`, `index.html`).

## 3. Commit

- Stage everything that belongs to the change: `git add -A`.
- Write the message from the actual diff: a short summary line, then one line
  per change in plain English. End with the attribution line from the session's
  instructions.
- Commit on `main`.

## 4. Push and confirm

- `git push origin main`.
- Confirm the push: `git rev-parse --short HEAD` must equal
  `git ls-remote origin main` (first 7 characters).
- Wait for the public site: pick a file changed in this commit that the site
  serves (for example `src/main.js`) and fetch
  `https://garycrook.github.io/Viaggi/<file>?x=<n>` every 20 seconds, up to
  about 3 minutes, until it contains a line from this change. Pages usually
  updates within a minute or two. If the change is only to files the site does
  not serve (notes, tools, iOS), skip this.

## 5. Report

In two or three plain sentences: what was committed, that GitHub matches the
Mac, and whether the public site has updated. If any step was skipped or the
site had not updated yet, say so plainly.

Do not edit `PROJECT_NOTES.md` as part of this routine unless Gary also asked
to save progress.
