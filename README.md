# SajiloDesign

A small, local-only, open-source design app for Android, built with Flutter.
No accounts, no backend, no ads or tracking — your designs live on your phone.

## Status

MVP in progress, built bottom-bar-first:

- [x] Bottom menu bar: **Home · Search · Create (+) · Library · Drafts**
- [x] Home: pick from included templates
- [x] Search: filter templates by name/category/size
- [x] Create (+, centre of the bar): blank canvas sizes (Instagram post, Story, Poster, Presentation, thumbnail)
- [x] Drafts: designs saved locally on the phone (tap to reopen, swipe-free delete button included)
- [ ] Editor: text, photo uploads, shapes, layers (next step)
- [ ] High-quality export + share (next step)

## Run

```sh
flutter pub get
flutter run            # needs an Android device/emulator
flutter test           # navigation + draft storage tests
```

Android only for now (see `android/`). iOS/web can be added later with
`flutter create --platforms=ios,web .` if wanted.

## License

MIT — see [LICENSE](LICENSE). Icons are Phosphor (MIT, vendored fonts in
`assets/fonts/`, see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)).
Bundled templates/fonts must stay openly licensed; keep credits in this
repo when adding assets.
