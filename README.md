# Rewind

A voice diary built in Flutter that is a cassette. Talk for a minute a day, and every week gets its own tape. Wind the reels with a finger and the sound bends with them, backwards too.

<p>
  <img src="docs/wind.gif" width="24%" alt="A finger winds the reels of a yellow cassette">
  <img src="docs/record.png" width="24%" alt="Recording a note onto a blue cassette">
  <img src="docs/home.png" width="24%" alt="This week's tape, with a note from a year ago">
  <img src="docs/shelf.png" width="24%" alt="A shelf of tapes, one for each week">
</p>

## Run it

You need a Mac with Xcode and [Flutter](https://docs.flutter.dev/get-started/install). It was built and tested with 3.50 on the iPhone simulator, so run `flutter upgrade` first if yours is older. It hasn't been tested on a real iPhone yet.

```bash
flutter pub get
flutter run
```

To see a shelf of made-up tapes, which are never saved:

```bash
flutter run --dart-define=SAMPLE=true
```

Only one package is used: `shared_preferences`, to save on the phone. There are no 3D files and no pictures of the cassette: Flutter draws it in layers, and the layers shift as it tilts.

**iPhone only.** The tape sound, recording and reminders are written in Swift. There is no Android folder.

## How it works

1. **Wake the tape.** Drag a reel round. The tune plays as fast as you turn it.
2. **Make it yours.** Six colours, and a label in your handwriting.
3. **Record.** Press the red button and talk.
4. **Wind it.** Hold a reel to pause, or turn it to go back and forth.
5. **A new tape every week.** Old ones go on the shelf. Search them by title, label or day.
6. **A year ago today.** If you recorded something on this date last year, home offers it.
7. **One reminder a day.** It stays quiet on days you already recorded.

## Make it yours

| To change | Open |
|---|---|
| Colours and text styles | `lib/core/theme.dart` |
| Colours of the cassettes | `plastics` in `lib/core/art.dart` |
| How the cassette is drawn | `lib/core/art.dart` and `lib/features/cassette_paint.dart` |
| The label's handwriting | `handwriting` in `lib/core/art.dart` |
| How the reels turn | `lib/features/tape.dart` |
| How long a note can be | `record` in `lib/features/stage.dart` |
| The words of a reminder | `ios/Runner/Reminders.swift` |
| The words in the onboarding | `_words` in `lib/features/onboarding.dart` |
| The tune | `tool/tune.py`, then run `python3 tool/tune.py` |
| How winding sounds | `ios/Runner/Deck.swift` |
| Logo | `tool/icon_test.dart`, then run `tool/icon.sh` on a Mac |
| App name, and why it needs the microphone | `ios/Runner/Info.plist` |
| App id | Replace `com.example.rewind` |

## Before you publish an app with it

- **Try it on real iPhones**, with headphones, on a call, and with the phone on silent.
- **Notes live on one phone.** There is no account and nothing is uploaded by the app, so deleting it deletes them. They are ordinary app files, so the owner's own iPhone backups can include them.
- **Reminders are planned 30 days ahead**, and again each time the app opens. If nobody opens it for a month, they stop.
- **The label uses Bradley Hand**, a font that comes with iOS. It is not in this kit.

## What's inside

| Folder | What it does |
|---|---|
| `lib/core/` | Saved tapes, reminders, the drawing of the cassette, theme and buttons |
| `lib/features/` | The tape and its reels, onboarding, home and the shelf |
| `ios/Runner/` | `Deck.swift` plays and records, `Reminders.swift` sends the notifications |
| `sounds/` | The tune, made by `tool/tune.py` |
| `test/` | Run with `flutter test` |

## If something goes wrong

- **Running on a real iPhone asks for a team:** open `ios/Runner.xcworkspace` in Xcode, choose Runner, then Signing & Capabilities, and pick your team.
- **It doesn't record:** check Settings, Privacy & Security, Microphone, Rewind.
- **"Resource fork, Finder information" on a Mac:** iCloud tags files on the Desktop and in Documents. Move the project to another folder, such as `~/dev`.

## Licence

Free to use in your own personal and commercial apps. Please don't resell or republish the kit itself. See [LICENSE](LICENSE).

The fonts, Bricolage Grotesque and Host Grotesk, have their own licence, the SIL Open Font License. It is in `fonts/`.
