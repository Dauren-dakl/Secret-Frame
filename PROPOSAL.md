# Secret Frame
**Mobile Development final project · Proposal for instructor approval**

**User and purpose.** Three to eight friends at an anime-club meetup pass one Android phone around and use spoken clues to discover who received a different character.

**One round.** Select Anime Mix or Naruto Only, enter player names, then pass the phone. Most players privately see character A; exactly one sees the paired character B. Both cards have the same design and neither identifies the player's role. Each player gives one indirect clue, then privately votes for another player. A unique top vote for the odd player wins for the majority; a tie or wrong accusation wins for the odd player. The result reveals both cards and the scene that explains the pairing.

| Feature and proposed owner | Screens and states |
|---|---|
| Catalogue · Samira | Character search has loading, results, empty and retry states. Character detail shows a portrait or fallback and an action to add the character to a deck. |
| Decks · Dauren | My Decks opens with “Create your first deck”. The editor supports create, rename, edit character pairs and confirmed delete. Deck detail joins saved entries to catalogue characters by ID. |
| Round · Dauren | Setup validates player names and deck eligibility. Private reveal advances once per player. Voting hides earlier ballots. Results reveal both characters and offer a rematch. |
| Account · Samira | Login restores a secure session. Settings offers sign-out and dark mode. About shows version, build mode, environment and host. |

**Data.** Jikan v4 provides paged character search at `https://api.jikan.moe/v4/characters?q=kakashi&page=1`. Character has an integer ID, name and nullable nested portrait URL. A local Python HTTP service backed by SQLite at `http://10.0.2.2:3000/decks` provides deck CRUD on the Android emulator. Deck has an ID, owner ID, title and pairs with two distinct character IDs, a shared scene or theme and a post-vote explanation. A reachable HTTPS collection endpoint is required for the phone release.

**Storage and device.** Secure storage holds the login token, preferences hold theme and a timestamped file caches catalogue pages. A short Android vibration signals when to pass the phone. Search and deck detail adapt at 600 px.

**Risks.** API downtime: show cached results with their age and bundle deterministic demo characters with original artwork. Accidental card disclosure: obscure the card on release, cancellation and app backgrounding; require a deliberate handoff before the next reveal.

**Approval record.** Awaiting instructor decision. Record the date and any agreed scope changes here.
