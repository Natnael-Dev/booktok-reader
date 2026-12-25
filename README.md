# BookTok

Read books, listen to audiobooks and follow podcasts in one Android app. There is
no account, and your library stays on your phone.

<p>
  <img src="docs/screenshots/home.webp" width="31%" alt="Home: reading streak, the current book and a reading activity chart">
  <img src="docs/screenshots/library.webp" width="31%" alt="Library: a grid of books with progress on each cover">
  <img src="docs/screenshots/reader.webp" width="31%" alt="Reader: a page of Moby-Dick on the Paper surface">
</p>

<sub>The app's own screens with sample data and public-domain titles.</sub>

## What it does

**Read**
- Opens EPUB, PDF and DOCX, from the app or from another app's Share or Open menu.
- Scroll, swipe through cards, or let the page scroll by itself. Tap zones and volume keys can turn pages.
- 12 typefaces, light and dark page colours, and controls for size, spacing, margins, warmth and brightness.
- Highlights, notes, bookmarks, search in the book, and dictionary and Wikipedia lookup.
- Splits Amharic text correctly, including older typesetting with no spaces.

**Listen**
- Audiobooks from your own files, or free ones from LibriVox and the Internet Archive.
- Podcasts by search or RSS link, with a queue, downloads and new-episode alerts.
- Background playback, speed, sleep timer, chapters and timestamped notes.
- Read-aloud with the phone's voice, or ElevenLabs and Addis AI voices with your own key.

**Find and organise**
- Free EPUBs from Project Gutenberg, and book search through Open Library.
- Collections that hold books, audiobooks and podcasts together.
- Reading stats, streaks, goals and home-screen widgets.
- Share cards for quotes, books and episodes.

**Ask (optional)**
- Chat about a book or passage, or get a recap, with your own Google AI Studio or
  Vercel AI Gateway key. The spoiler guard uses how far you have read.

## Status

In development. There is no published release yet, so you need to build it yourself.
Android is the only platform the app is built and checked for. The iOS, desktop and web
folders come from Flutter's project setup and have not been tested.

## Build and run

You need Flutter 3.47.9 (the version CI uses), Java 17 and the Android SDK. The app
runs on Android 7.0 or later.

```sh
flutter pub get
flutter run                  # on a connected phone or emulator
flutter build apk --debug    # build/app/outputs/flutter-apk/app-debug.apk
```

Check a change with:

```sh
flutter analyze
flutter test
```

On Windows, turn on Developer Mode first. Flutter needs it to link plugins.

For signed builds, see [docs/android-release.md](docs/android-release.md).

## Privacy and network use

Books, notes, listening history and settings are saved in the app's own storage. The
app has no server of its own and no analytics. It contacts other services only for
these features:

| Feature | Service |
| --- | --- |
| Book details and covers | Open Library, Google Books |
| Free books | Project Gutenberg, through Gutendex |
| Free audiobooks | LibriVox, Internet Archive |
| Podcasts | Apple Podcasts directory, and each show's own feed and media host |
| Word lookup | dictionaryapi.dev, Wiktionary, Wikipedia |
| Reading typefaces that are not bundled | Google Fonts |
| AI assistant, with your key | Google AI Studio or Vercel AI Gateway |
| Online voices, with your key | ElevenLabs or Addis AI |

- Looking up details for a new book sends its title and author. You can turn this off
  with **Settings > Auto-fetch metadata**.
- The AI assistant sends your question and parts of the book. Online voices send the text to be read.
- API keys are kept in the phone's secure storage and are left out of backups.
- A backup is one JSON file that you export and import yourself. It does not include
  the book and audio files.
- Android's own device backup may include the app's data, depending on your phone's settings.

## Project layout

| Path | Contents |
| --- | --- |
| `lib/core/` | Theme, typography, shared controls and settings |
| `lib/models/` | Books, documents, audiobooks, podcasts and annotations |
| `lib/services/` | Storage, file parsers, playback, downloads, catalogues, AI and stats |
| `lib/screens/` | Screens, with the reader in `lib/screens/reader/` |
| `lib/widgets/` | Larger pieces shared by a few screens |
| `android/` | Android project, with Kotlin code for widgets, downloads and podcast checks |
| `test/` | Unit and widget tests |
| `site/` | Landing page, built with SvelteKit. See [site/README.md](site/README.md) |

## Built with

Flutter and Dart, with [pdfrx](https://pub.dev/packages/pdfrx) for PDF pages,
[audioplayers](https://pub.dev/packages/audioplayers) and
[audio_service](https://pub.dev/packages/audio_service) for playback,
[flutter_tts](https://pub.dev/packages/flutter_tts) for the phone's voice, and
[omni_ai](https://pub.dev/packages/omni_ai) for AI providers.

The bundled Inter and Literata typefaces are under the SIL Open Font License. The
licence texts are in `assets/fonts/`.

## Credits

BookTok builds on an earlier reader app by [dagmawibabi](https://github.com/dagmawibabi), used with permission.
