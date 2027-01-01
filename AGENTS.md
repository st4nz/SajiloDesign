# AGENTS.md

This file is the operating manual for any agent (human or AI) working in
this repository. Read it before making changes.

## Project

- **Name:** SajiloDesign (repo), published as `design_maker` (package).
- **Type:** Flutter app, Android-only for now.
- **Purpose:** A small, local-only, open-source design app. No accounts, no
  backend, no ads or tracking. Designs live on the phone.
- **Stack:** Flutter 3.x / Dart 3.x, Material 3, `shared_preferences` for
  local draft storage.

## Hard rules

1. **Local-first.** Drafts persist via `shared_preferences` only; no
   accounts, analytics, ads, behavioral tracking, or backend. The allowed
   network calls are the in-app updater (this repo's GitHub Releases API),
   Elements photo search (Wikimedia Commons / Openverse; selected photos are
   downloaded locally on mobile so drafts stay offline-readable), and opt-out
   anonymous Sentry crash/session reporting (off when `SENTRY_DSN` is unset or
   toggled off in `More → Preferences`).
2. **No backend.** Do not introduce servers, auth, or cloud sync.
3. **Android-first.** iOS/web are optional later; do not break Android builds.
4. **Conventional Commits.** Every change is committed with a conventional
   commit message (`feat:`, `fix:`, `docs:`, `chore:`, `refactor:`, `test:`,
   `style:`). One logical change per commit.
5. **Tests must pass.** Run `flutter test` before committing. Do not commit
   red tests.
6. **Small diffs.** Prefer editing existing files over new abstractions. No
   speculative features beyond the README roadmap.
7. **Minimal glass only.** Always keep `theme: const GlassThemeData.minimal()`
   in `LiquidGlassWidgets.wrap(...)`, use `GlassSurfaceStyle.solid` on
   scrolling cards/lists/modals, and keep the editor bottom toolbar solid
   white (no heavy refraction shaders).

## Repository layout

- `lib/` — app code (`main.dart`, `models/`, `screens/`, `services/`,
  `widgets/`, `data/`).
- `test/` — widget + storage tests.
- `assets/fonts/` — bundled Devanagari and Latin fonts.
- `brain/` — decision log, facts, taste, voice, and changelog (see below). Read before
  non-trivial work.
- `tool/` — small local/CI utilities (`update_changelog.dart`).

## Workflow for agents

1. Read `brain/decision.md`, `brain/facts.md`, `brain/taste.md`,
   `brain/voice.md` before planning.
2. Track release notes in `brain/changelog.md` (single source of truth).
   Categorized entries are auto-generated from Conventional Commits via
   `dart run tool/update_changelog.dart` (updates `## [Unreleased]`; pass
   `--version <x.y.z>` on release — CI also runs this on `v*` tags).
3. Make the smallest change that satisfies the task.
4. Run `flutter analyze` and `flutter test`.
5. Update `brain/decision.md`, `brain/facts.md`, or `brain/taste.md` whenever
   a durable decision, new fact, or preference comes up (before committing).
6. Commit with a conventional commit message describing the *why*.
7. Push to `origin main` when asked.

## Naming

- Package name stays `design_maker` (pubspec). Product name is SajiloDesign.
- Screens are `*_screen.dart`, widgets `*_widget.dart`/in `widgets/`.

## Out of scope (do not add without explicit request)

- Cloud sync, user accounts, behavioral analytics/ads.
- iOS/web platform scaffolding.
- New dependencies beyond what's needed for a task.
