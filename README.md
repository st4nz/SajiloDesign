# SajiloDesign

A small, local-only, open-source design app for Android, built with Flutter.
No accounts, no backend, no ads or tracking — your designs live on your phone.

## Status

MVP in progress, built bottom-bar-first:

- [x] Bottom bar: **Home · Templates · Create (+) · Library · Drafts**
- [x] Home: continue editing your last draft, suggested templates, browse categories, quick sizes
- [x] Templates: filter by name/category/size; open to edit live
- [x] Create (+, centre of bar): blank canvas sizes (1:1, 9:16, A4, 16:9)
- [x] Drafts: saved locally on the phone; tap to reopen; confirmation before delete
- [x] Editor: text (Mukta, Poppins, Noto Serif Devanagari...), photo uploads, shapes, backgrounds, layers, undo/redo
- [ ] High-quality export + share (next step)

## Run

```sh
flutter pub get
flutter run        # needs an Android device/emulator
flutter test       # navigation, draft storage + editor tests
```

Android only for now (see `android/`). iOS/web can be added later if wanted.

## Tech

- Flutter 3.x / Dart 3.x, Material 3
- `shared_preferences` for local draft storage (`drafts_v1`)
- `liquid_glass_widgets` with `GlassThemeData.minimal()` (shader-free, runs on budget Android)
- `image_picker` / `file_picker` / `path_provider` for local photo handling
- Phosphor icon fonts (vendored); Mukta / Poppins / Noto Devanagari / Yatra One fonts

## Conventions

Changes are committed with Conventional Commits (`feat:`, `fix:`, `docs:`, `chore:`, `refactor:`, `test:`, `style:`), one logical change per commit. Tests must pass (`flutter test`) before committing.

## License

GPL-3.0-only — see [LICENSE](LICENSE). Icons are Phosphor (MIT, vendored fonts in `assets/fonts/`); bundled templates/fonts must stay openly licensed — keep credits in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) when adding assets.
