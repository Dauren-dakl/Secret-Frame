# Secret Frame — proposed ownership

| Partner | GitHub | Sole feature ownership | Shared work they lead | Individual demo |
|---|---|---|---|---|
| Urmanova Samira | Samikosh | Catalogue, Account | HTTP client, sealed API errors, secure storage, catalogue file cache | Search Kakashi, open details, demonstrate cached search and session restoration. |
| Shaldarbek Dauren | Dauren-dakl | Decks, Round | CRUD backend, Android signing, build configuration and release evidence | Edit a deck, start the round, reveal roles privately, vote and explain the outcome. |

Each owner writes model and widget tests for their features. The other partner reviews the pull request. Confirm the proposed split together before submission. Review and commit evidence must come from actual work. Check each partner's share with `git shortlog -sn --all` against the 35% minimum.

## Services and storage

- Catalogue base URL: https://api.jikan.moe/v4. Debounce search, request the next page from the API, cache successful pages by query and page, and mark cached results as offline.
- Deck CRUD: Python HTTP server with SQLite, emulator base URL http://10.0.2.2:3000. GET/POST /decks and PUT/DELETE /decks/:id. Record the production HTTPS URL once provisioned. Failed writes preserve the draft and offer Retry.
- Auth: offline demo or token-based POST /register, /login and /logout, token in secure storage, 401 clears the session. Keep all players in a round on the same phone under the host's account.
- Defence: USE_FAKES=true selects deterministic repositories; provide a bundled deck and inject a seeded random source for repeatable odd-player and character assignments.

## Acceptance examples

1. Three players receive two identical character cards and one different character card; none is labelled as the odd card. Backgrounding the app obscures the visible card.
2. The deck-detail model resolves both saved character IDs for each pair. A missing catalogue item has a visible fallback.
3. Each player casts one ballot and cannot select themselves. A tie lets the odd player escape.
4. Each feature has a widget test plus a separate auth-gate test. Target at least 15 passing tests in under 15 seconds offline.

## Milestones

- Proposal: record instructor approval, confirm owners and capture real Postman responses from both APIs.
- v1.0.0: signed ARM64 APK, at least five screens and ten tests.
- v1.1.0 or later: full scope, signed APK, symbols, four screenshots, real-phone About screenshot, changelog and two-minute recording.

## Review evidence for submission

Keep each contributor's GitHub identity on their own commits. Link the reviewed PR for each owned area here after both reviews. Run `git shortlog -sn --all` in the shared repository and record the two counts and percentages alongside those links. The supplied source archive contains no Git history, so it provides no contribution percentages by itself.
