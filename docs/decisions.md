# Architecture decisions

| Owner | Decision | Alternative considered |
|---|---|---|
| Samira | Jikan v4 performs character search and pagination. | Download the whole catalogue and filter locally. |
| Samira | Debounce text input for 400 ms and reject obsolete responses with a request ticket. | Send a request on every keystroke and accept results in arrival order. |
| Samira | Cache successful catalogue pages as JSON on disk by query and page. | Keep results in memory, where they disappear after restart. |
| Samira | Keep the account token in secure storage and wire authenticated 401 responses to the session gate. | Store the token with UI preferences. |
| Samira | Use sealed, typed API errors and a message switch. | Display the same generic message for offline, deleted resources and server errors. |
| Samira | Adapt the catalogue with a LayoutBuilder breakpoint at 600 px. | Select a layout based on Android device type. |
| Samira | Keep language and theme preferences on the device. | Require a network account to change appearance. |
| Dauren | Use a Python HTTP service with a SQLite owner-scoped collection. | Introduce a remote backend SDK or share one deck list across accounts. |
| Dauren | Resolve bundled pair IDs and custom personas inside DeckModel. | Perform character lookups inside individual list tiles. |
| Dauren | Update the current deck model after successful writes. | Make a second network request before reporting a write as successful. |
| Dauren | Rotate the odd role through the current set of players and seed the demo generator. | Choose the odd player independently with replacement on every round. |
| Dauren | Use one session-scoped round model with explicit handoff, clues, vote and result phases. | Store unrelated booleans separately in the screens. |
| Dauren | Hide the card on release, cancellation and backgrounding. | Leave the card visible until the Next button is tapped. |
| Dauren | Record history locally after the last valid ballot. | Ask the server to persist every ballot during a private round. |
