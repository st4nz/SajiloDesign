# Facts

Durable facts about me and the project. Update when something becomes true.

## About me

- GitHub: st4nz.
- I want agents to commit every change using Conventional Commits.
- I keep project context in `brain/` so it survives between sessions.

## About the project

- Repo: https://github.com/st4nz/SajiloDesign
- Package name: `design_maker`; product name: SajiloDesign.
- Flutter app, Android only for now, Material 3.
- Local-first: no accounts, no backend, no ads, no behavioral tracking (allowed network
  calls: GitHub Releases updater, Wikimedia Commons / Openverse photo
  search inside Elements, and opt-out anonymous Sentry crash/session reporting via `SENTRY_DSN`).
- Drafts stored with `shared_preferences` under key `drafts_v1`.
- Bottom bar: Home · Templates · Create (+) · Library · More (drafts moved to Library; deleted drafts go to local `TrashStore` under `trash/`).
- Template categories: `News`, `Sports`, `Marriage Invitation`, `Birthdays`, `Resume` with 512×512 WebP preview strips in `assets/categories/`; Quick sizes ("Start designing") use 512×512 WebP in `assets/sizes/`; empty states (`trash`, `uploads`, `drafts`, `templates`, `search`, `history`) use transparent 512×512 WebP images in `assets/empty/` rendered via `EmptyStateView`. All bundled raster art (templates, categories, sizes, elements, mockups, empty) is WebP; only `assets/branding/app_icon.png` stays PNG (launcher icon source).
- Template image folders under `assets/templates/images/`: organize by category (and festival subfolder): `news/`, `marriage/`, `festivals/new_year/`, `festivals/tamu_lhosar/` (add each new subfolder explicitly in `pubspec.yaml` because Flutter assets are not recursive, and add a matching rule in `migrateTemplateImagePath` if relocating existing assets).
- Toast policy: zero `SnackBar` / `ScaffoldMessenger` calls in `lib/`; feedback uses inline status or `GlassDialog`.
- Android `applicationId`: `com.sajilodesign.app`.
- Android media permissions for the custom Camera roll sheet (`photo_manager`): `READ_MEDIA_IMAGES` + `READ_MEDIA_VIDEO` are both required on Android 13+, plus `READ_MEDIA_VISUAL_USER_SELECTED` for Android 14 limited access (without `READ_MEDIA_VIDEO`, gallery videos never appear in the home `+` picker).
- Android share sheet target: `MainActivity` declares `ACTION_SEND` for `image/*` and `video/*`; shared content URIs are copied into `filesDir/uploads` and sent to Dart via `com.sajilodesign.app/shared_media` (`getSharedMedia` cold start / `onSharedMedia` warm start), which opens a new draft in the editor.
- Tests: `flutter test` (navigation, draft storage, and editor persistence).
- Elements category art: full-bleed Canva-style 512×512 WebP in `assets/elements/` (`shapes.webp`, `photos.webp`, `grids.webp`, etc.).
- UI icons: `tabler_icons_plus` (Tabler Icons v3.62.0 webfont, tree-shaken in release builds).
- Social brand SVGs: 20 Simple Icons SVGs (~18 KB total) in `assets/social/`, rendered via `flutter_svg: ^2.6.0` in `ShareSheet` (`discord`, `facebook`, `gmail`, `googledrive`, `googlemaps`, `instagram`, `messenger`, `pinterest`, `reddit`, `snapchat`, `spotify`, `telegram`, `threads`, `tiktok`, `viber`, `whatsapp`, `x`, `youtube`, `youtubemusic`, `youtubeshorts`). On Android, `MainActivity.kt` (`com.sajilodesign.app/share`) filters to installed packages declared in `AndroidManifest.xml` `<queries>` and targets direct `ACTION_SEND` intents (falling back cleanly to `share_plus` elsewhere).
- Distribution: sideloaded APK from GitHub Releases (no Play Store).
- In-app updater: checks GitHub Releases at startup and when resumed
  (network fetches throttled to once an hour, cached newer releases still
  prompt on every app open; "Later" snoozes reminders for 5 hours),
  downloads the ABI-matched APK to the cache and opens Android's package
  installer.

## Status

- Beta: version restarted at `0.x`; current release is `0.9.7`
  (`v1.0.0` release deleted). Changelog in `brain/changelog.md`
  (auto-updated and categorized from Conventional Commits via
  `tool/update_changelog.dart`, and automatically written on `v*` tag releases in CI).
- Done: bottom bar (`Home · Templates · Create (+) · Library · More`), home templates, templates filter, create canvas sizes / Camera roll picker, drafts in Library with cached sorting, canvas editor (text + lists + curved text + effect presets, 30+ Devanagari/Latin fonts with search/filters/recents + `.ttf` import, shapes, photos, 14-tool image suite, U²-Net BG removal, backgrounds, layers, Copy/Paste style, Tidy up, Document + Photo + Brand colors, Font-style Color strip, canvas eyedropper, undo/redo incl. Resize Design smart reflow, multi-page drafts + magnetic pull-to-add + redesigned overview grid, PNG/JPG/SVG/multi-page PDF export with page selector & print crop marks, offline mockup scenes, local Data Charts, Canva-level multi-kit Brand Kit with palettes/6-tier typography/logo color extraction/Shuffle & Apply fonts/JSON import-export, Wikipedia+Openverse photo search), CI with per-ABI APKs on GitHub Releases, in-app updater.
- Large screens split into focused modules: `canvas_screen.dart` (4,576 → 1,752 lines), `more_screen.dart` (1,731 → 386), `export_sheet.dart` (1,105 → 757), `element_view.dart` (1,014 → 622), `home_screen.dart` (926 → 299), `color_picker_sheet.dart` (907 → 652).
- Next: real-device frame profiling and more mockup scenes.
