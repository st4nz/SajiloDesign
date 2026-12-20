# Changelog

All notable changes to SajiloDesign. The format follows
[Keep a Changelog](https://keepachangelog.com) and versions use
[Semantic Versioning](https://semver.org).

This file is auto-updated and categorized from Conventional Commits by
`tool/update_changelog.dart` (run locally or automatically on `v*` release tags).

## [Unreleased]

## [0.2.0] - 2026-12-20

First beta release, published as split APKs on GitHub Releases.

### Added

- Editor: inline text editing on the canvas (double-tap a text layer),
  rotation handle, pinch zoom/pan, snapping to canvas edges and centre,
  aspect-ratio lock, opacity, bold/italic/text-align, align-to-canvas,
  image fill/fit, layer lock and duplicate, delete with undo, and an
  empty-canvas hint.
- Export: PNG/JPG at up to full design resolution with quality control
  and transparent-background option; images are saved straight to the
  device gallery and can also be shared.
- Templates: News templates 1-5 with replaceable photo slots; a dynamic
  Home with "Continue designing", suggested templates and category
  browsing.
- Branding: SajiloDesign wordmark launcher icon and a text splash screen
  (सजिलो Design.).
- In-app updater: checks GitHub Releases at startup and on resume
  (throttled hourly), downloads the APK matching the device ABI, and
  opens Android's installer. "Later" snoozes reminders for 24 hours.
- CI: analyze + test on every push, per-ABI release APKs, and a GitHub
  Release with changelog notes on every `v*` tag.

### Changed

- Versioning restarted at `0.x` beta (the earlier `v1.0.0` release was
  removed).
- Default glass theme is the shader-free `GlassThemeData.minimal()` for
  budget phones.

### Fixed

- One drag or inline edit is one undo step instead of one per frame.
- Draft saves are serialized so an earlier slow write cannot overwrite a
  newer one.
- Undo restores the canvas background too.
- Update checks no longer throw on web builds.

## [0.1.0] - 2026-12-19

Initial MVP: bottom navigation (Home · Templates · Create · Library ·
Drafts), local draft storage, canvas editor with text/shapes/photos,
layers, undo/redo, custom font import and export/share.

[0.2.0]: https://github.com/st4nz/SajiloDesign/releases/tag/v0.2.0
[0.1.0]: https://github.com/st4nz/SajiloDesign/releases/tag/v0.1.0
