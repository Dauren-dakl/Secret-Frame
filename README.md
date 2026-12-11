# Secret Frame

Three to eight friends pass one phone around and use spoken clues to guess who received a different anime character. The two built-in decks contain 250 unique pairs built from 183 characters.

## Open and run

Use Flutter 3.24.5 with JDK 17 or 21, Android SDK 35 and NDK 26.3.11579264. Open this directory in Android Studio. Run from the directory containing `pubspec.yaml`.

```sh
flutter pub get
flutter run --dart-define-from-file=env/demo.json
```

In the exam demo, open the app offline and select a built-in deck or create your own. Type three names on separate lines. Each player holds the card to reveal their character, releases to hide it, then passes the phone. After the clues and private ballots, open Profile → Game History to see the completed round.

For the live-service debug build, start `python server/app.py` on the development machine and then run `flutter run --dart-define-from-file=env/local.json` on an Android emulator. Create an account on the sign-in screen. Catalogue requests use Jikan v4. The deck backend is `http://10.0.2.2:3000` on the emulator. A real-device live release needs a reachable HTTPS host for the Python service.

## Demo media

The screenshots and main-flow recording were captured in the Flutter browser build.

- [Home and built-in decks](docs/screenshots/01-home.png)
- [Character search](docs/screenshots/02-catalogue.png)
- [Private card reveal](docs/screenshots/03-private-card.png)
- [Round history](docs/screenshots/04-history.png)
- [Main-flow recording](docs/secret_frame_demo.mp4)

## Architecture

1. Flutter views observe models implemented with ChangeNotifier and call feature repositories.
2. The catalogue repository uses paged Jikan queries and a file cache with an offline indicator.
3. The deck model joins bundled character IDs with custom character data and delegates CRUD to local or HTTP storage.
4. The round model owns the handoff, clues, hidden ballots and final outcome.
5. The account gate uses secure storage for the token. Device preferences hold appearance and local game history.

See [architecture decisions](docs/decisions.md) and [ownership](TEAM.md). Portrait source URLs are in [character_image_sources.json](docs/character_image_sources.json).

| Partner | Features | Shared work |
|---|---|---|
| Urmanova Samira | Catalogue and Account | API client, errors and storage |
| Shaldarbek Dauren | Decks and Round | CRUD service, Android signing and release |

## Verification

```sh
flutter pub get --offline
flutter test --no-pub --dart-define=USE_FAKES=true
flutter analyze --no-pub
dart format --output=none --set-exit-if-changed .
bash tool/check_layers.sh
python -m unittest discover -s server -v
```

All 35 Flutter tests and the SQLite HTTP integration test passed. See [verification results](docs/verification.md) for scope and evidence.

## Release

Set `storeFile`, `keyAlias`, `storePassword` and `keyPassword` in a local `android/key.properties` pointing to the team's release keystore. Leave the keystore and properties outside version control. Store symbol archives separately for each release. Build the offline exam APK with:

```sh
flutter build apk --release --target-platform android-arm64 --split-per-abi --obfuscate --split-debug-info=build/symbols/v1.1.0 --dart-define-from-file=env/demo.json
```

The exam APK was signed with a temporary exam certificate. [APK verification](docs/release/apk-verification.txt) records its checksum and certificate. The matching ARM64 symbols are packaged with the original submission files.

For a live-service build, use a private environment JSON with `USE_FAKES` set to false, `ENV` set to production, and `COLLECTION_URL` set to the deployed HTTPS endpoint.

### Release checklist

- [x] Application ID and display name
- [x] Android icon and splash resources
- [x] Version and build number bumped in pubspec
- [x] Changelog entry
- [x] About displays version, mode, environment and hosts
- [ ] Team-owned signing key used for GitHub distribution
- [x] Signed ARM64 APK built and verified
- [x] Obfuscation and per-version symbols verified
- [ ] GitHub milestone v1.0.0 and exam release v1.1.0 linked
- [x] Four app screenshots added to docs
- [ ] Installed on a physical phone over mobile data
- [ ] Physical phone About screenshot saved as `docs/screenshot_about_release.png`
- [x] Two-minute main-flow recording saved or linked
- [ ] Both review links, contribution percentages and instructor approval recorded
