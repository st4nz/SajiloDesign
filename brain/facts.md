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
- Local-first: no accounts, no backend, no ads, no tracking (allowed network
  calls: GitHub Releases updater and Wikimedia Commons / Openverse photo
  search inside Elements).
- Drafts stored with `shared_preferences` under key `drafts_v1`.
- Bottom bar: Home · Templates · Create (+) · Library · More (drafts moved to Library; deleted drafts go to local `TrashStore` under `trash/`).
- Template categories: `News`, `Sports`, `Marriage Invitation`, `Birthdays`, `Resume` with 512×512 JPEG preview strips in `assets/categories/`; Quick sizes ("Start designing") use 512×512 JPEGs in `assets/sizes/`; empty states (`trash`, `uploads`, `drafts`, `templates`, `search`, `history`) use transparent 512×512 PNGs in `assets/empty/` rendered via `EmptyStateView`.
- Toast policy: zero `SnackBar` / `ScaffoldMessenger` calls in `lib/`; feedback uses inline status or `GlassDialog`.
- Android `applicationId`: `com.sajilodesign.app`.
- Tests: `flutter test` (navigation, draft storage, and editor persistence).
- Elements category art: 512×512 PNGs in `assets/elements/` (`shapes.png`, `photos.png`, `grids.png`; resized from 16.1 MB down to 693 KB total).
- Fonts: Phosphor icon fonts in `assets/fonts/`.
- Social brand SVGs: 20 Simple Icons SVGs (~18 KB total) in `assets/social/`, rendered via `flutter_svg: ^2.6.0` in `ShareSheet` (`discord`, `facebook`, `gmail`, `googledrive`, `googlemaps`, `instagram`, `messenger`, `pinterest`, `reddit`, `snapchat`, `spotify`, `telegram`, `threads`, `tiktok`, `viber`, `whatsapp`, `x`, `youtube`, `youtubemusic`, `youtubeshorts`). On Android, `MainActivity.kt` (`com.sajilodesign.app/share`) filters to installed packages declared in `AndroidManifest.xml` `<queries>` and targets direct `ACTION_SEND` intents (falling back cleanly to `share_plus` elsewhere).
- Distribution: sideloaded APK from GitHub Releases (no Play Store).
- In-app updater: checks GitHub Releases at startup and when resumed
  (throttled to once an hour; "Later" snoozes reminders for 24 hours),
  downloads the ABI-matched APK to the cache and opens Android's package
  installer.

## Status

- Beta: version restarted at `0.x`; current release is `0.3.0`
  (`v1.0.0` release deleted). Changelog in `brain/changelog.md`
  (auto-updated and categorized from Conventional Commits via
  `tool/update_changelog.dart`, and automatically written on `v*` tag releases in CI).
- Done: bottom bar, home templates, templates filter, create canvas sizes, drafts, canvas editor (text, shapes, photos, backgrounds, layers, undo/redo), CI with per-ABI APKs on GitHub Releases, in-app updater. Editor depth added: full HSV color picker with gradients, text outline/shadow/decoration/vertical align, image filter presets (saturation, temperature, tint, vignette, duotone) and in-frame crop, multi-select + grouping, element smart guides, rulers/grid/margins, edge handles, 15° rotation snap, numeric position fields, background photos, grid spacing/radius, layer thumbnails/rename, local version history.
- Next: high-quality export/share.
