# Decisions

How decisions get made on this project, and the record of ones already made.

## How I decide

- Default is the smallest thing that works. New abstraction only when the
  second use case is real, not imagined.
- Local-only beats convenient. If a feature needs a server, it needs a better
  design first.
- Bottom-bar-first: navigation shape is settled before screens are fleshed out.
- Prefer boring, well-known Flutter/Material patterns over clever ones.
- When two options are close, pick the one that is easier to delete later.
- Decisions that matter get written here with the reason, not just the result.

## Decision log

- **2025-12-19 — Project is SajiloDesign, local-only Android Flutter app.**
  Because a design app with no account friction is the point.
- **2025-12-19 — Bottom bar: Home · Search · Create (+) · Library · Drafts.**
  Five slots, create in the centre as the primary action.
- **2025-12-19 — Draft storage via `shared_preferences` JSON.**
  Zero backend, tiny dependency, good enough for drafts.
- **2025-12-19 — Adopt AGENTS.md + brain/ for agent context.**
  Keeps decisions, facts, taste and voice in the repo instead of in chat.
- **2026-12-19 — Always use `GlassThemeData.minimal()` (shader-free glass).**
  Because heavy fragment shaders hurt GPU/battery on budget Android devices and web. Alternative considered: default `GlassThemeData()` / `GlassQuality.premium` (rejected: unnecessary shader cost while `GlassSurfaceStyle.solid` covers cards and a solid docked toolbar covers the editor).

- **2026-12-19 — Version restarts at `0.1.0` beta; `v1.0.0` release deleted.**
  Because the app is still beta and a 1.0 tag overstated its maturity.
- **2026-12-19 — Updates ship through GitHub Releases, not the Play Store.**
  The app is sideloaded, so the in-app updater reads this repo's GitHub
  Releases API (only network call allowed), throttled to once an hour.
  Alternative considered: Play in-app updates (rejected: requires Play
  distribution and Play services).

- **2026-12-20 — Single changelog in `brain/changelog.md`, auto-categorized from Conventional Commits.**
  Because project context lives in `brain/`, and generating categorized release notes via `tool/update_changelog.dart` (and on `v*` tags in CI) removes manual copy/paste drift between releases and GitHub Release notes. Alternative considered: keeping a duplicate root `CHANGELOG.md` (rejected: two sources of truth).

- **2026-12-20 — Allow Wikimedia Commons / Openverse photo search in Elements.**
  Because the user wanted online photo search inside Elements without accounts, API keys, or fragile Google Images scraping. Selected photos are saved locally into `uploads/` on device so drafts remain offline-readable. Alternative considered: strict local-only picker (rejected by user).

- **2026-12-20 — Offline background removal via bundled U²-Net-P (`flutter_litert` Play services runtime).**
  Because `lapiz96/bg_model` ships no pre-trained weights, while official U²-Net-P (Apache-2.0, 4.58 MB) handles people and objects completely offline via Google AI Edge's `flutter_litert` (successor to discontinued `tflite_flutter`). Using `flutterLitert.runtime=playServices` avoids bundling native `.so` runtimes in the APK (only the ~4 MB model is added); devices without Google Play services show a friendly message. Alternatives considered: ML Kit Selfie Segmentation (rejected: portraits only) and bundled LiteRT runtime (rejected: adds ~8–14 MB per ABI).

- **2026-12-20 — Switch project license from MIT to `GPL-3.0-only`.**
  Because strong copyleft keeps forks and derivative builds open-source while remaining compatible with bundled third-party licenses (Phosphor Icons MIT, fonts SIL OFL 1.1, U²-Net-P Apache-2.0). Alternative considered: dual-licensing `GPL-3.0 OR BSD-3-Clause` (rejected: recipients could simply choose permissive BSD-3-Clause, defeating copyleft).

- **2026-12-24 — Custom Canva-inspired `SajiloSlider` powers every slider.**
  Replaces `GlassSlider`/Material `Slider` across `EditorSlider` (Spacing, Corners, Transparency, Text style, Effects, Stroke weight) and Download Size with a single shader-free `CustomPainter` slider matching the Canva reference in brand red: `8px` rounded pill track (`#E6E8EC` bg, `#D62828` fill; fills from center when `min < 0 && max > 0`), small `#757A82` end-cap dot on the right tip, `27px` white circle thumb with `1.2px` `#D1D5DB` border + soft shadow (grows to `30px` + faint red halo while dragging), optional `defaultValue` tick notch with haptic snap (`10` on Grid spacing, `1×` on Download Size), instant `touchSlop: 4` drag/tap response, and full slider `Semantics`.

- **2026-12-24 — Reusable 14-tool image editing suite (`lib/widgets/image_tools/`).**
  Image contextual bar order: Replace (`CameraRollSheet`), Adjust (`ImageAdjustSheet`: Reset, Auto adjust, 13 params with `SajiloSlider` above strip), BG remover (`BgRemovalOverlay` animated scan beam on image, zero toast, Undo restores), Pixel eraser (`PixelEraserScreen`: Erase/Restore, brush size slider, Undo/Redo/Reset, PNG saved to `uploads/`), Filters (`ImageFiltersSheet`: real image thumbnails), Crop (darkened margin veil + 4 side edge handles), Flip (`ImageFlipSheet`), Style (reused `EffectsSheet`), Corners (reused `CornersSheet` with polygon `Sides` hidden on images), Shadow (`ImageShadowSheet`: None + 7 presets + Blur slider), Transparency, Layers, Position, Nudge. Extended `EditorElement` with backwards-compatible JSON fields (`highlights`, `shadows`, `whites`, `blacks`, `vibrance`, `sharpness`, `clarity`, `cropLeft/Top/Right/Bottom`).

- **2026-12-24 — Offline dominant-color extraction via `ImagePaletteService`.**
  Uses the already-bundled `image: ^4.13.1` package (downsampled to `48px`, skips alpha, saturation-boosted quantization, Euclidean distance `>= 52`, cached per path). Publishes `ImagePaletteService.activeCanvasColors` so **every** `ColorPickerSheet` and `ColorSwatchStrip` suggests colors from images on the canvas automatically. Selecting an image also shows a **Colors** action (`PhotoColorsGlyph`) opening `ImageColorsSheet` (Set BG, Set border, Copy hex with inline checkmark).

- **2026-12-23 — Position panel uses Arrange / Align / Advanced tabs.**
  Because the reference separates layer order, canvas alignment, and the
  numeric width/height/ratio/x/y/rotate fields instead of stacking every
  control in one sheet. Alternative considered: keep the single long
  "Position & size" sheet (rejected: tall, and mixed unrelated controls).

- **2026-12-23 — Stay pure Flutter; no Rust/native compute core.**
  Because the UI, text shaping, and gestures are the hard part and Flutter already ships them; a native core would add a second toolchain (Rust + NDK) to build and CI for gains limited to export encoding and background removal. If a hot path ever needs it, port one measured function behind a Dart interface. Alternative considered: Rust core via `flutter_rust_bridge` (rejected for now: build complexity outweighs unmeasured speedups).

- **2026-12-24 — Bottom bar changes to Home · Templates · Create (+) · Library · More.**
  Because all saved drafts now live in **Library** (with live search), freeing the last tab for a minimalist **More** hub (My fonts, My uploads, Trash, Help & feedback, Privacy policy, About with manual update check).

- **2026-12-24 — Soft-delete drafts into local `TrashStore` (`trash/`).**
  Because accidental deletes on mobile should be recoverable offline without cloud backups. Users can restore or permanently delete items from **More → Trash**.

- **2026-12-24 — No `SnackBar` bottom toasts anywhere in the app.**
  Because the user strongly dislikes bottom toast popups (e.g. `"You're on the latest version."`). Use inline status states (like the `Up to date` row inside About) or `GlassDialog` for confirmations and errors.

- **2026-12-24 — Shared scroll-morphing pinned headers without `Opacity` `saveLayer`.**
  Because `Opacity` allocated an offscreen layer per scroll frame and caused jitter on Android. Headers across Home, Templates, Library, More, and pushed sub-pages interpolate colors/transforms directly inside a `RepaintBoundary` + `ClipRect`.

- **2026-12-24 — One shared `CameraRollSheet` media picker everywhere in the app.**
  Because the user wanted a single consistent Canva-style Camera roll (centered title, `Recents ∨` album dropdown, 3-column grid with `Camera` tile first) instead of mixing raw `ImagePicker` prompts and generic bottom sheets. All photo picking (bottom bar `+`, editor Camera roll, Replace photo / empty grid slot tap, canvas background photo, Elements gallery, and Uploads upload) now routes through `CameraRollSheet.show(context)` (and `CameraRollSheet.pickFromCamera(context)` for direct Camera tiles). `camera_roll_sheet.dart` is the sole owner of `image_picker`, `photo_manager`, and saving copies into `uploads/`.

- **2026-12-24 — Editor (`CanvasScreen`) uses a full-bleed red gradient top bar and sharp-cornered blank stage.**
  Because the user wants the Canva-style editor chrome (`#8F1D1D → #D62828 → #EF4444` header with borderless white `<`, `•••`, Export icons, Undo/Redo hidden until history exists so the bar stays uncluttered and doesn't shift under taps once active, no title/size clutter, flat `#F1F2F4` stage, sharp square artboard with no empty-state text). The docked editor bottom toolbar stays shader-free and now uses the matching `#F1F2F4` surface (no top border) with extra bottom padding (`18px`) so the icons sit higher.

- **2026-12-24 — Unsnapped drag anchor, scoped `_canvasTick` rebuilds, and free pasteboard with export-only crop.**
  Because mutating `e.x`/`e.y` in place with snap deltas trapped elements on guide lines, Flutter's default `ScaleGestureRecognizer` pan slop (`36px`) made drags feel stuck, full-screen `setState` ran on every drag frame, and `ClipRRect` blocked elements from leaving the artboard. Drags now lower element `touchSlop` to `4px` (winning cleanly over `InteractiveViewer`), track unsnapped pointer coordinates (`_dragRawX`/`_dragRawY`), divide deltas by live zoom scale, use `HitTestBehavior.opaque` + `DragStartBehavior.down`, notify only the canvas layer via `_canvasTick`, allow elements anywhere on the stage behind a subtle `#F1F2F4` crop veil, and render an export-only clipped `RepaintBoundary` strictly to the artboard frame.

- **2026-12-24 — Whole-canvas selection and backwards-compatible multi-page drafts (`extraPages`).**
  Because page 0 continues mirroring `Draft`'s top-level `elements` and `background*` fields while pages 1..n persist in `extraPages`, every existing preview, test, and saved JSON keeps working unchanged. Tapping the empty artboard selects the whole page (blue outline + Color/Photo/Add page/Duplicate/Delete/Select all/Done bar); swiping horizontally on the stage slides side-by-side (and past the last page adds a new blank canvas); the centered page dots + `X/Y` count pill below the canvas or a 2-finger pinch-down (`scale < 0.80`) opens the numbered `PagesOverviewScreen` grid.

- **2026-12-24 — Editor header puts Undo/Redo on the left and quick Download on the right with a `Download complete` sheet.**
  Matches Canva's editor toolbar (`<`, Undo/Redo when history exists | `•••`, quick Download, Export). Both quick Download (1-tap PNG) and Export→Save reuse `showDownloadCompleteSheet` showing a green checkmark, preview card, title, `Saved to your gallery`, outlined `Share`, and brand-red `Done` button (no external Photos launcher dependency).

- **2026-12-24 — Editor Share button opens a searchable social `ShareSheet` with bottom `Download` button.**
  Shows Facebook, Instagram, TikTok, WhatsApp, Messenger, and More with live search filtering (handing the exported PNG to the OS share sheet via `share_plus` with no extra native app-query plugin). Bottom black `Download` button opens the redesigned Canva-style `ExportSheet` (File type dropdown with tinted icon badges including red `Icons.picture_as_pdf_rounded` for PDF, `PNG Suggested`, `JPG`, `PDF`; grouped soft settings cards; Size slider with tick labels; JPG `Low`/`Medium`/`High`; PDF `Digital`/`Print` + stronger `Compress PDF` capping scale to `1×` and JPEG quality to `45%`; transparent PNG toggle; local `Save download settings` via `shared_preferences`; black `Download` button with white text; no fake Pro crowns or unimplemented formats).

- **2026-12-24 — Editor `•••` menu uses an anchored top-right white popover below the header.**
  Replaces the pink-tinted M3 `PopupMenuButton` and avoids covering the canvas from the bottom. Anchors directly under `•••` via `_moreButtonKey` with a transparent dismiss barrier, crisp white card, draft title + size readout, `Version history` (plus conditional `Select all`/`Deselect`), and live compact black `Switch` toggles for `Rulers`, `Grid`, and `Margins`.

- **2026-12-24 — Grids insert directly with Canva sky/cloud/hills placeholders, locked single slots, and whole-grid resize.**
  Tapping a grid in the 3-column Elements → Grids view closes Elements and inserts it immediately with the whole grid selected (flush outer edges, `gapRatio: 0.014` = `10` on a `0–100` Spacing scale, `borderRadius: 0`, blue outline + 8 resize handles + floating Duplicate/Delete pill). First tap on an unselected grid selects the whole grid; second tap drills into a single locked photo slot (Replace, Crop, Remove BG, Corners, **Spacing** `0–100` slider with no Delete button, **Grid**, Effects, Transparency, Layers). Whole-grid resize handles shrink/stretch all cells together; dragging inside a whole-grid selection moves all cells smoothly (dragging does not collapse selection); duplicating assigns a fresh `gridId`.

- **2026-12-24 — Gradle resolves via Google's GCS Maven Central mirror first, and CI caches `~/.gradle`.**
  Because `repo.maven.apache.org` rate-limits shared GitHub runner IPs (HTTP 429 on `kotlin-gradle-plugins-bom`), which failed `build-apk` before compilation. Alternative considered: per-build retry flags or a third-party retry plugin (rejected: extra dependency, and the mirror removes the trigger).

## Format for new entries

```
- **YYYY-MM-DD — <decision>.**
  Because <reason>. Alternative considered: <option> (rejected: <why>).
```

- **2026-12-25 — Magnetic full-pull threshold to add a new page.**
  Small swipes and flicks on the last page accidentally created blank pages. Adding a page by swiping now requires pulling past `max(180px, 55% of canvasWidth)` with haptic feedback and resistance; releasing early smoothly snaps back (`Curves.easeOutBack`).

- **2026-12-25 — Multi-page PDF 1.4 export + page selector with zero extra packages.**
  Generalizes `CanvasExporter.buildSinglePagePdf` into `buildMultiPagePdf` writing pure PDF 1.4 `/Pages` + `/Page` objects directly, paired with page-selector chips in `ExportSheet`.

- **2026-12-25 — Split monolithic screens into focused files (`part` + standalone helpers).**
  Keeps `canvas_screen.dart` (1,752 lines), `more_screen.dart` (386), `export_sheet.dart` (757), `element_view.dart` (622), `home_screen.dart` (299), and `color_picker_sheet.dart` (652) readable while introducing zero runtime overhead or abstraction churn.

- **2026-12-26 — Main menu canvas popups dock above the `#F3F4F7` `EditorBottomBar`; contextual popups stay modal.**
  Main menu tools (`Templates`, `Elements`, `Text`, `Uploads`, and `Layers` opened from the main bar) pass `docked: true` to `showCanvasModalPopup` (`_CanvasSheetRoute` in a nested stage `Navigator`), keeping the `#F3F4F7` main bottom nav bar (matching the `#F3F4F7` canvas stage background) visible and interactive underneath. Contextual selection popups (`docked: false`, default) remain modal bottom sheets over the floating `_SelectionBar` pill while keeping the exact same Elements height (`stageHeight * 0.48`, `18px` drag handle, `18px` top radius). Alternative considered: docking contextual popups above `_SelectionBar` too (rejected by user: rule is strictly for the main canvas menu).

- **2026-12-26 — Every popup inside `CanvasScreen` matches the exact Elements panel height.**
  Centralized in `lib/widgets/canvas_popup.dart` (`kCanvasPopupExtent = 0.48`, `CanvasPopupMetrics`, `showCanvasGlassPopup`, `showCanvasModalPopup`) so every canvas tool popup has the exact same pixel height as Elements (`stageHeight * 0.48`, `18px` drag handle, `18px` top radius) and keeps the artboard at one steady scale while users scroll inside each popup. Alternative considered: per-sheet fitted heights (`0.30` / `0.44` / `0.52` / `0.62` / `0.78`) (rejected: inconsistent popup jumping requested to be unified).

- **2026-12-25 — Smaller, lighter bottom nav icons (`iconSize: 21`, Regular strokes).**
  Bold Phosphor glyphs at default `24px` looked too heavy on the main bottom bar; `PhosphorIconsRegular` at `21px` (and `Icons.more_horiz`) matches the light visual weight across all tabs and the `+` button.

- **2026-12-25 — Bump patch digit (e.g., `0.6.0` → `0.6.1`) on beta releases.**
  Preserves minor version headroom while iterating in `0.x` beta.

- **2026-12-25 — Sign CI release APKs with a stable keystore via GitHub Secrets.**
  Ephemeral debug keystores on each GitHub Actions runner caused Android `"package conflicts with an existing package"` errors on in-place updates; decoding `ANDROID_KEYSTORE_BASE64` + credentials in CI keeps every release signed with one consistent key.

- **2026-12-25 — Unify all UI icons on `lucide_icons_flutter`.**
  Replaced mixed vendored Phosphor fonts (125 calls, with `Phosphor-Fill` unused and `Phosphor-Bold` used once) and Material `Icons.*` (143 calls) with tree-shaken `LucideIcons` for consistent stroke weight and ~1.4 MB smaller bundled font assets.

- **2026-12-27 — Offline mockup frames with a tap-to-fill screen slot.**
  Because a scene PNG whose screen cut-out is transparent (alpha 0) can be an image element with `mockupAsset` + a normalized `mockupScreen` rect: the element draws the user's photo clipped inside the screen under the scene overlay, and an empty screen shows an "Add photo" placeholder whose tap opens the Camera Roll picker. First scene: `assets/mockups/iphone18_pro_max.png` (screen `0.3423,0.1519 → 0.6572,0.8477`); Elements → Mockups inserts a square element sized `max(canvasW, canvasH)` centered. Alternative considered: a separate composer that downloads a composed 2048² PNG (rejected: mockups should stay editable canvas elements like every other Elements item).

- **2026-12-27 — Query Wikipedia `pageimages` alongside Openverse for public-figure portraits.**
  Because Wikimedia Commons `generator=search` frequently returns `cirrussearch-too-busy-error` and misses official portraits, while Wikipedia `pageimages` (using `ne.wikipedia.org` for Devanagari queries, `en.wikipedia.org` otherwise) returns the exact official portrait first with zero API keys, merged ahead of Openverse results (with Commons kept as fallback). Alternative considered: Pexels/Unsplash/Pixabay (rejected: requires API keys and doesn't cover politicians/public figures well).

- **2026-12-27 — Local-only Canva Pro feature suite (Resize Design, Brand Kit, PDF crop marks + SVG, Charts).**
  Because the user wanted top-tier Canva productivity features without breaking the no-backend / zero-new-deps rule: `resizeDraft` proportionally reflows all pages (with `EditorSnapshot` carrying `width`/`height` for Undo), `BrandKitStore` persists brand name/colors/fonts/logos in `shared_preferences` and surfaces colors in `ColorPickerSheet`, `CanvasExporter.buildMultiPagePdf` adds optional 18pt bleed + vector crop marks while `SvgExporter` writes clean SVG 1.1 XML, and `ElementType.chart` renders bar/horizontal-bar/pie charts via `ChartPainter` in both canvas, preview, and SVG. (Curved text already existed via `textCurve`.)

- **2026-12-27 — Upgrade Brand Kit to Canva-level local multi-kit system (`brand_kits_v2`).**
  Because a single flat list of colors/logos lacked real brand-system workflows: `BrandKitStore` now supports multiple switchable kits (migrating `brand_kit_v1` automatically), multiple named color palettes with starter presets and hex copy/edit, 6-tier typography hierarchy (Title/Subtitle/Heading/Subheading/Body/Caption with searchable font picker, weight, and default size), labeled logos with offline dominant-color extraction via `ImagePaletteService`, reusable brand graphics/watermarks, voice guidelines, and portable JSON export/import. `BrandStyleApplier` powers 1-tap contrast-aware **Shuffle colors** and **Apply fonts** in the docked editor `BrandSheet` (single undoable `_mutate` step). Alternative considered: cloud brand sync (rejected: local-only hard rule).

- **2026-12-28 — Unified Canva-grade canvas chrome (`#ECEEF2` stage, `#2563EB` handles with shadows, solid action pill, dashed snap guides).**
  Because mixing raw `Colors.blue`, translucent `ElementActionPill`, a faint artboard shadow on `#F3F4F7`, bordered `_SelectionBar`, and solid full-canvas guides made the editor feel rougher than Canva. Stage and main bottom bar moved to `#ECEEF2` with a layered artboard shadow, calmer `#B91C1C → #D62828` header, solid white `ElementActionPill`, borderless `_SelectionBar` with scroll edge fades, dashed `#E11D48` guides, tabular `_sizeBadge`, and cleaner `18px` rulers. Element corner handles now scale text `fontSize` proportionally and hide handle dots mid-drag; the black rotate handle sits below the element.

- **2026-12-29 — Replace `lucide_icons_flutter` with `tabler_icons_plus` across the app.**
  Because the user wanted Tabler Icons (`tablericons.com`) as the single icon set. Using `tabler_icons_plus: ^3.62.0` keeps font-based `IconData` compatibility with tree-shaking in release builds while preserving MIT-compatible licensing under `GPL-3.0-only`. Alternative considered: `tabler_icons_next` SVG widgets (rejected: breaks `IconData`-typed helper APIs across 60+ files).

- **2026-12-29 — Canvas `•••` menu becomes a Canva-style bottom sheet with real local actions.**
  Supersedes the small top-right anchored popover so every real editor file action lives in one clean scrollable bottom sheet matching the user's Canva reference: bold inline rename title + folder/size line, **Mode** (`Editing` / read-only `Viewing` preview hiding the editor bar with a quick `Viewing | Edit` pill), Create new design, Upload files, Make a copy, Resize, View all pages, inline **Rulers and guides** subview (Rulers/Grid/Margins + Select all/Deselect), Save (`All changes saved`), **Save to favorites** (heart toggle persisted via `Draft.starred`), Download, Share, Version history, Move to trash (with `GlassDialog` confirmation), inline **Find and replace text** across all pages, and **Help**. Cloud-only/fake items (Pro crowns, Move, Comments, Analytics, Settings, Accessibility) are omitted.

- **2026-12-29 — Local-only Dark mode (`Light` / `Dark` / `System`) via `ThemeStore`.**
  Stored locally in `shared_preferences` (`theme_mode_v1`, defaulting to `ThemeMode.light` for zero surprise on existing tests/installs) and toggled via **More → Preferences → Appearance**. `_buildTheme(brightness:)` supplies matching dark surfaces (`#141518` canvas/scaffold, `#1C1D22` sheets, `#23252C` soft fills, `#F3F4F6` ink, `#2B2E36` hairlines) and adapts `GlassBackdrop`, main screens, shared dialogs/sheets, and canvas editor chrome while leaving design artboards untouched (user artwork is never inverted).

- **2027-01-01 — Startup work runs after the first frame and AppShell commits loads in one rebuild.**
  Because awaiting `FontStore` / `BrandKitStore` / `ThemeStore` / `LiquidGlassWidgets.initialize()` before `runApp` held back the splash, and five separate startup loads each called `setState` on `AppShell` (rebuilding all four tabs per load). Stores now warm up in a post-frame callback (`ThemeStore.mode` already notifies `MaterialApp`), and `_loadInitialData` / `_reloadDraftsAndTrash` commit parallel loads (record `.wait`) with a single `setState`.

- **2027-01-01 — CI release builds pass `--split-debug-info`.**
  Because separating DWARF from the AOT snapshot shrinks `libapp.so` from 11.5 MB to 10.0 MB per ABI (~1.5 MB, measured locally on arm64). Alternative considered: `--obfuscate` too (rejected: makes stack traces need the symbol file everywhere for no size gain over split-debug-info alone).

- **2027-01-01 — Bundle all raster art as WebP (`cwebp -q 86 -m 6 -alpha_q 100`).**
  Because the PNG/JPEG template art, category tiles, and quick-size previews compressed from 1.31 MB to 567 KB (-57%). Template image references now use `.webp`, and `migrateTemplateImagePath` rewrites `asset:assets/templates/images/*.(png|jpg|jpeg)` paths from old drafts, backgrounds, and recent elements to `.webp` on load so existing designs keep working. `assets/branding/app_icon.png` stays PNG (launcher icon source).

- **2027-01-01 — Shader-free dual-corner brand gradient glow on `GlassBackdrop` and pill search bars.**
  Matches the Canva-style light/dark glowing header aesthetic in SajiloDesign's warm-coral ↔ crimson palette (`#FFAA80`/`#EF4444` light, subtle `#9A3412`/`#DC2626` dark) using `DecoratedBox` radial gradients inside a `RepaintBoundary` (zero fragment shaders, zero `Opacity` `saveLayer`). `glowSearchBarDecoration` gives Home, Templates, and Library search pills a matching crimson border and outer halo, while the Home headline uses `onSurface` ink with `designing` set in bundled `DancingScript` in `primary` red.

- **2027-01-01 — Organize `assets/templates/images/` by category and festival subfolder.**
  Template art now lives under `news/`, `marriage/`, `festivals/new_year/`, and `festivals/tamu_lhosar/` (each registered explicitly in `pubspec.yaml`). `migrateTemplateImagePath` rewrites legacy flat `.png`/`.jpg`/`.jpeg`/`.webp` paths into their subfolder `.webp` paths on load so existing drafts keep working.

- **2027-01-01 — All bottom sheets use Canva-style edge-to-edge geometry via `showAppSheet` (`kAppSheetTopRadius = 20`).**
  `GlassModalSheet.show` defaults to iOS 27 floating margins (`horizontalMargin: 8`, `bottomMargin: 8`, `topBorderRadius: 38`, rounded bottom corners), leaving side and bottom gaps around sheets. Centralizing every call through `showAppSheet` in `lib/widgets/glass_surface.dart` (and matching `bottomSheetTheme` + `showModalBottomSheet` + `kCanvasPopupTopRadius` to `20`) makes every popup full-width, flush with the bottom edge, flat on the bottom, and uniformly rounded on top.

- **2027-01-01 — Switch app UI font from `Poppins` to static `InterUI` (`400`/`500`/`600`/`700`).**
  `Poppins` only bundled `400` and `700`, causing every `w500` and `w600` across the UI to snap to Bold (`700`). `assets/fonts/InterUI/` bundles four static SIL OFL 1.1 Latin TTFs (`~66 KB` each, `usWeightClass` `400`/`500`/`600`/`700`) so every `FontWeight` renders accurately across the app without variable-font `FontVariation` boilerplate. Variable `Inter.ttf` stays registered for canvas templates, and `SajiloDesign.` keeps `Poppins` on the wordmark.

- **2027-01-01 — Opt-out anonymous Sentry crash & session telemetry (`TelemetryService`).**
  Because the user wanted free crash reports and anonymous unique-user counts with nothing else, `sentry_flutter` (Developer free tier: 5,000 errors/mo + release health) runs strictly in anonymous mode: `sendDefaultPii = false`, `enableAutoSessionTracking = true`, `enableNativeCrashHandling = true`, and tracing, profiling, replays, screenshots, view hierarchy, and all breadcrumbs (`maxBreadcrumbs = 0`) disabled. DSN is injected via `--dart-define=SENTRY_DSN=...` (no-op in tests, dev builds, and forks). Enabled by default with an instant off switch (`telemetry_enabled_v1`) under `More → Preferences → Anonymous telemetry` that closes/restarts Sentry live. Alternative considered: Firebase Crashlytics/Analytics (rejected: heavier SDK, Play-Services coupling, broader tracking defaults).
