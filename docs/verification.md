# Exam verification

Verified with Flutter 3.24.5 and Dart 3.5.4. The raw offline test results are in [verification-results.txt](verification-results.txt).

| Check | Result |
|---|---|
| Flutter suite | 35 of 35 passed. 8.684 seconds wall time after dependency setup, under the 15-second limit. External IP connections were blocked for this run, with loopback available for the test runner. |
| Backend integration | Passed against the actual Python HTTP service and a temporary SQLite database. Registration, login, logout, CRUD and owner isolation were exercised over loopback. |
| Static analysis | `flutter analyze --no-pub` reported no issues. |
| Formatting | `dart format --output=none --set-exit-if-changed .` passed. |
| Layer script | `bash tool/check_layers.sh` exited 0 and printed no violations. |
| Additional source checks | The Dart AST check found no `print()`, null assertions, empty catches or `build()` methods longer than 60 lines under `lib/`. |
| Android APK | ARM64 release v1.1.0 built (pubspec build 2, Android split version code 2002) with Flutter obfuscation and split debug symbols. APK signature and package metadata were verified with Android SDK tools. The certificate is for the exam build. |
| Public Jikan request | The external request returned HTTP 503 from the available network route. Parsing, server-side query and paging, on-disk fallback and recovery passed with a controlled HTTP client. |

## Final brief coverage

| Requirements | Evidence and current status |
|---|---|
| F1–F5 | Four owned features, all reached from the main flow. Tests cover the gate, secure token restore/clear, HTTP 401, query and paging, and the model join for deck characters. |
| F6 | Catalogue and decks change to two columns at 600 px, verified at 599 and 600. All four tabs were exercised at a 2× text scale on a 360 px viewport. The app has both themes. |
| F7 | Tests cover player limits, duplicate names, private reveal, form creation and state transitions. Delete and round cancellation use confirmations. |
| F8–F10 | SQLite CRUD, separate owners and server-side logout tested live on loopback. Dart tests exercise offline cache and retry, 503 with a status and 401 session expiry. External Jikan reachability remains unverified. |
| F11–F13 | Offline fake mode, fixed-seed role rotation and 35 tests. Analyzer, formatting and layer script passed. |
| F14 | Fourteen owner-attributed decisions in [decisions.md](decisions.md). |
| F15–F17 | GitHub milestone and final release records, team signing evidence and the physical Android About photo must be verified separately. No physical phone was available for this run. |
| F18 | README, four screenshots and a main-flow recording. Images and video are from the Flutter browser build and are labelled as such. |
| Lab 2 R1–R45 | The final brief references these rules. Their individual descriptions are in the separate Lab 2 brief, which was not present in the supplied files. |

Instructor approval, actual PR reviews and the 35% contribution threshold need records from the shared repository. The project archive does not include a Git history.
