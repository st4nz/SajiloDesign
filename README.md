<div align="center">

# SajiloDesign

**सजिलो Design.**

A fast, local-first, open-source design app for Android — built with Flutter.
No accounts, no backend, no ads, and no tracking. Your designs stay on your phone.

[![CI](https://github.com/st4nz/SajiloDesign/actions/workflows/flutter_ci.yml/badge.svg)](https://github.com/st4nz/SajiloDesign/actions/workflows/flutter_ci.yml)
[![Release](https://img.shields.io/github/v/release/st4nz/SajiloDesign?include_prereleases&label=release)](https://github.com/st4nz/SajiloDesign/releases)
[![License: GPL-3.0-only](https://img.shields.io/badge/license-GPL--3.0--only-blue.svg)](LICENSE)
[![Platform: Android](https://img.shields.io/badge/platform-Android-3DDC84.svg?logo=android&logoColor=white)](https://github.com/st4nz/SajiloDesign/releases)
[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B.svg?logo=flutter&logoColor=white)](https://flutter.dev)

[Download APK](https://github.com/st4nz/SajiloDesign/releases) · [Changelog](brain/changelog.md) · [Report a Bug](https://github.com/st4nz/SajiloDesign/issues) · [Third-Party Notices](THIRD_PARTY_NOTICES.md)

</div>

---

## Why SajiloDesign?

- **Local-first & private.** Drafts, uploads, and custom fonts live on your device. No sign-ups, no cloud lock-in, no analytics.
- **Built for Nepali & Latin designs.** Ships with 33 open-licensed fonts (11 Devanagari + 22 Latin) plus ready-to-edit Festival, News, Marriage Invitation, and Resume templates.
- **Lightweight on budget phones.** Uses shader-free minimal glass UI (`GlassThemeData.minimal()`) and Google Play services LiteRT runtime so APKs stay lean.

> **Network transparency:** The app makes only two optional network calls — checking this repository's GitHub Releases API for in-app updates, and searching Wikimedia Commons / Openverse inside **Elements → Photos** (selected photos are saved locally so drafts stay offline-readable).

## Features

### Canvas Editor
- Double-tap inline text editing, rotation handle, pinch zoom/pan, and aspect-ratio lock.
- Smart snapping to canvas edges and centre with haptic feedback, plus 1 px / 10 px nudge controls.
- Full undo/redo history (including canvas background changes), layer lock, duplicate, reorder, and delete with undo.
- Text formatting: line height, letter spacing, uppercase, drop shadow, highlight pill, bold/italic, and alignment.
- Element styling & effects: borders, corner radius, opacity, flip H/V, brightness, contrast, and blur.

### Elements & Media
- Unified **Elements** hub with instant search and recently used items.
- **79 vector shapes** across Basic, Stars & Badges, Arrows & Callouts, and Lines.
- **11 grid layouts** with per-slot photo replacement.
- **Tools dock:** Select, Draw (Pen, Marker, Highlighter, Eraser), Shapes, Lines (Straight, Elbow, Curved), Sticky note, Text, Signature (Text, Draw, Upload), and editable vector tables.
- **Photo search** via Wikimedia Commons (with Openverse fallback), cached locally on device.
- **Offline background removal** powered by bundled U²-Net-P (`u2netp.tflite`, 4.58 MB, runs locally via LiteRT).

### Templates, Fonts & Drafts
- **24 starter templates** — 11 Festivals, 8 News, 3 Nepali Marriage Invitation, and 2 Resume layouts (with Sports category ready to grow).
- **33 bundled fonts** — 11 Devanagari (Mukta, Poppins, Noto Sans/Serif Devanagari, Yatra One, Khand, Rozha One, Kalam, Hind, Martel, Baloo 2) and 22 Latin fonts plus local TTF/OTF font import.
- **Custom canvas sizes** (200–4000 px) alongside quick presets (Instagram post, Story/Reel, A4 poster, Presentation, Video thumbnail).
- Local draft management with rename, duplicate, confirm-before-delete, and Home suggestions.

### Export & Updates
- Export as **PNG**, **JPG** (quality control + transparent background option for PNG), **SVG**, or multi-page **PDF 1.4**.
- **Mockup** scenes: 4 bundled device mockups (iPhone 18 Pro Max, iPhone 16 Pro desk/office, MacBook Pro desk) from Elements → Mockups — tap the screen to pick a photo, then move/resize it like any image and export.
- Save directly to the device gallery or share via Android's native share sheet.
- Built-in **GitHub Releases updater** that downloads the ABI-matched APK and prompts Android's package installer (throttled hourly; snoozable for 24 hours).

## Download

SajiloDesign is distributed as sideloaded APKs via [GitHub Releases](https://github.com/st4nz/SajiloDesign/releases) (no Play Store). Pick the file matching your device:

| APK | Device ABI |
| --- | --- |
| `app-arm64-v8a-release.apk` | Most modern Android phones (recommended) |
| `app-armeabi-v7a-release.apk` | Older 32-bit Android phones |
| `app-x86_64-release.apk` | Emulators / x86_64 tablets |

> On-device background removal uses Google Play services' LiteRT runtime. Devices without Play services still work normally and show a friendly notice if you tap **Remove background**.

## Getting Started

### Prerequisites
- Flutter 3.x (Dart `^3.13.4`) — CI builds with Flutter `3.47.5` and Java `17`
- Android SDK / connected device or emulator

### Run & Test

```sh
git clone https://github.com/st4nz/SajiloDesign.git
cd SajiloDesign
flutter pub get
flutter run          # launch on connected Android device/emulator
flutter analyze      # static analysis
flutter test         # unit, widget, and storage tests
```

### Build Release APKs

```sh
flutter build apk --release --split-per-abi
```

Output APKs are written to `build/app/outputs/flutter-apk/`.

## Project Structure

```text
lib/
  data/         # catalog, presets, fonts, element definitions, templates/
  models/       # Draft and EditorElement models
  screens/      # Home, Search/Templates, Library, Drafts, Splash, editor/
  services/     # draft store, font store, export, bg removal, photo search, updater
  widgets/      # shared canvas/UI widgets and elements/ subviews
test/           # unit, widget, persistence, export, and tool tests
tool/           # update_changelog.dart (auto-generates brain/changelog.md)
brain/          # decision log, facts, taste, voice, and changelog
assets/         # template images, Devanagari & Latin fonts, U²-Net-P model
```

## Tech Stack

- **Framework:** Flutter 3.x / Dart 3.x, Material 3
- **UI:** `liquid_glass_widgets` with shader-free `GlassThemeData.minimal()`
- **Storage:** `shared_preferences` (`drafts_v1`), `path_provider`
- **Media & Export:** `image_picker`, `file_picker`, `image`, `gal`, `share_plus`, pure-Dart PDF 1.4 writer
- **ML:** `flutter_litert` (Play services runtime) + Apache-2.0 `u2netp.tflite`
- **Networking & Updates:** `http`, `package_info_plus`

## Roadmap

- [ ] Sports template pack and additional community templates
- [ ] More News and invitation layouts
- [ ] On-device verification of APK size and LiteRT background removal across budget Android hardware
- [ ] Optional iOS/web support later

## Contributing

Contributions, templates, fonts (openly licensed only), and bug reports are welcome.

1. Read [AGENTS.md](AGENTS.md) and the notes in `brain/` (`decision.md`, `facts.md`, `taste.md`, `voice.md`).
2. Keep diffs small and follow existing architecture (local-first, no accounts/tracking, minimal glass only).
3. Use [Conventional Commits](https://www.conventionalcommits.org/) (`feat:`, `fix:`, `docs:`, `chore:`, `refactor:`, `test:`, `style:`, `perf:`), one logical change per commit.
4. Run `flutter analyze` and `flutter test` before opening a pull request.
5. Credit any new bundled font, icon, image, or model in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## Releases & Changelog

Release notes live in [brain/changelog.md](brain/changelog.md) (single source of truth). Pushing a `v*` tag triggers [`.github/workflows/flutter_ci.yml`](.github/workflows/flutter_ci.yml) to run tests, build split-per-ABI APKs, categorize commits via `tool/update_changelog.dart`, and publish a GitHub Release.

To preview changelog updates locally:

```sh
dart run tool/update_changelog.dart
```

## License

SajiloDesign is licensed under the **GNU General Public License v3.0 only** (`GPL-3.0-only`) — see [LICENSE](LICENSE).

Third-party assets stay under their respective open licenses (Lucide Icons under ISC/MIT, bundled Devanagari and Latin fonts under SIL OFL 1.1, and U²-Net-P under Apache-2.0) — see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
