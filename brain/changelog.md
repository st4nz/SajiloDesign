# Changelog

All notable changes to SajiloDesign. The format follows
[Keep a Changelog](https://keepachangelog.com) and versions use
[Semantic Versioning](https://semver.org).

This file is auto-updated and categorized from Conventional Commits by
`tool/update_changelog.dart` (run locally or automatically on `v*` release tags).

## [Unreleased]

## [0.9.7] - 2027-01-01

### Added

- Match SplashScreen to app icon DMSans style and smooth playback (b8d0006)
- Match SplashScreen arrow dive, wipe reveal, and tapered swoosh to video (f35df54)
- Rebuild SplashScreen with pure-Flutter Sajilo crop-mark animation (2fdbf42)
- Use SVG and Tabler icon badges in Start from popup (4c64acb)
- Switch app UI font to static Inter 400-700 weights (584c4ab)
- Remove pixel size subtitles from Home Start designing chips (eb34e0c)
- Apply aspect-normalized border-only cards to Library (48ba7ba)
- Hide draft options button on Home Continue Designing cards (df358df)
- Enlarge Home Continue Designing cards to Canva proportions (5e18463)
- Switch Home recent strip to aspect-normalized Continue Designing cards (0b51b14)
- **editor:** Add Canva-style InlineTextEditBar above keyboard (e04633c)
- **editor:** Open inline text edit on single tap when already selected (0f4f27e)

### Changed

- Revert "feat: apply aspect-normalized border-only cards to Library" (dc18d31)
- **editor:** Redesign Text styles sheet with open Canva hierarchy (1d3065e)
- **editor:** Make contextual selection bar slim with SafeArea outside pill (2e6d576)
- **editor:** Use true Regular Poppins weight on InlineTextEditBar (ec77931)
- **editor:** Refine InlineTextEditBar to lighter Canva weights (94c6964)

### Fixed

- Start SplashGate after first frame so arrow dive plays from top (f37daf3)
- Give Start from sheet handle clearance and cleaner option cards (663077e)
- **editor:** Open color strip after text edit and remove single-tap delay (7da2b1b)
- **editor:** Center Text styles header and fix row hierarchy & fit (b7a625a)
- **editor:** Keep blue frame on editing text and hide page indicator (ac12d23)
- **editor:** Hide selection chrome and highlight text when editing inline (1ed3d75)
- **editor:** Lift toolbar and shrink canvas above keyboard during text edit (bea407a)
- **android:** Enable edge-to-edge and clear grey status bar scrim (021f7c1)
- **headers:** Extend solid scrolled top bars behind status bar (b4a2fc7)

### Maintenance

- Update app icon and regenerate Android launcher mipmaps (13bb8bf)

## [0.9.6] - 2027-01-01

### Added

- **ui:** Add crimson gradient glow backdrop, headline, and search pills (260f2f7)

### Changed

- **more:** Extract Help & Privacy policy text to more_info_content.dart (6fad47b)
- **home:** Add more vertical margin around search bar (48b3d5d)
- **home:** Apply variable wght=700 to DancingScript designing (5c5791f)
- **home:** Remove Start creating hero card from empty Home (214b1a0)
- **home:** Redesign Start creating card to match glowing chrome (caf680d)
- **home:** Tint cursive designing word in brand red (48a9fea)
- **home:** Use plain ink headline with DancingScript cursive designing (3698779)
- **ui:** Dial back dark-mode gradient glow so it stays subtle (0b1b653)

### Fixed

- **sheets:** Unify remaining bottom sheet top radii to kAppSheetTopRadius (a155576)
- **sheets:** Align all modal bottom sheets edge-to-edge like Canva (ebe2223)

### Performance

- **assets:** Convert bundled JPEG/PNG art to WebP (56698d5)
- **startup:** Warm stores after first frame and batch shell loads (fa69272)

### Documentation

- **help:** Expand help & feedback with developer contact email (e09b8f4)
- **privacy:** Expand in-app privacy policy with full accurate details (c56fcee)

### Maintenance

- **assets:** Organize template images into category subfolders (1d00d99)
- **ci:** Strip DWARF from release APKs with --split-debug-info (6f91076)

## [0.9.5] - 2026-12-30

### Added

- **video:** Add settings icon to transition cards (d0f8957)
- **video:** Add downloading sheet and background MP4 export service (d367bb7)
- **video:** Horizontal transition carousel with duration settings (918b0c9)
- **video:** Add transitions between sequential timeline clips (85e794a)
- **video:** Add images to the video timeline as 5s clips (1bbe040)
- **video:** Add 5s blank video clip from timeline plus menu (38c8fbe)
- **video:** Add Media/Camera Roll/Blank menu to timeline plus button (672bce7)

### Changed

- **video:** Use theme accent and smaller transition cards (64adc2d)

### Fixed

- **video:** Open transition settings only when tapping the selected transition (0d34c65)
- **video:** Remove Material-less text underlines and close icon from Add sheet (97673ef)
- **video:** Size timeline track from actual clip and transition widths (57b7aa5)
- **video:** Make images sequential timeline clips instead of overlays (f7f5fef)
- **video:** Open add-clip menu to the right of the plus button (2830fe9)
- **video:** Keep add-clip popup from moving with timeline scroll (13dd2bc)
- **video:** Make blank clip white and restore white canvas after deleting clips (f4150da)
- **video:** Use bundled asset URL for blank clip on web (33b3a2d)
- **video:** Pause and seek when scrubbing timeline during playback (fe7ece2)

## [0.9.4] - 2026-12-30

### Added

- **share:** Accept shared gallery images and videos from Android share sheet (da89379)

### Fixed

- **video:** Declare Android 13+ media video permissions for gallery videos (94fa6ec)

## [0.9.3] - 2026-12-30

### Added

- **video:** Add timeline editor, gallery video picker, and Media3 MP4 export (4fa666e)
- **tools:** Add tools dock, ink menu, motion polish, and audit fixes (e667b53)

### Performance

- **core:** Cache painters, parallelize IO, and dedupe saves without UI changes (77406da)
- **ui:** Resize thumbnails, cache search/suggestions, and drop off-screen work (24c6f50)

### Documentation

- Sync README and facts with current catalog counts and tools (e716332)

### Maintenance

- **cleanup:** Remove unused editor sheets, glyphs, and helpers (cbca3d6)

## [0.9.2] - 2026-12-29

### Added

- **home:** Add Nepali festival urgency and interaction-based template ranking (fbe4e25)
- **templates:** Add Golden Teal and Warm Ivory Tamu Lhosar templates (a853ff4)
- **templates:** Add Tamu Lhosar Couple Story (1080x1920) template (95c2a69)
- **templates:** Add Tamu Lhosar Midnight Glow template reusing existing assets (2a27aac)
- **templates:** Split Festivals into New Year and Tamu Lhosar rows (e2d5d6c)
- **templates:** Add Tamu Lhosar Madal Greeting template under Festivals (bdc7d53)
- **templates:** Add Tamu Lhosar celebration template under Festivals (d42ff66)
- **home:** Add Nepali Festivals category thumbnail (2f809ad)
- **templates:** Add Save as template and My templates shelf in Library (ed24515)
- **templates:** Export, share, and import portable template JSON files (943dc13)
- **home:** Boost New Year templates in suggestions during Dec 20-Jan 15 (8ea705b)
- **templates:** Add Phewa Lanterns New Year 2027 celestial template (d619793)
- **templates:** Add editorial Chitwan Rhino New Year 2027 template (a6f08dd)
- **templates:** Add Machhapuchhre New Year 2027 template under Festivals (39b1f91)
- **templates:** Switch Boudhanath template copy to New Year 2027 (2b2e5e7)
- **templates:** Add Boudhanath & Himalaya Nepal template under Festivals (037f73e)
- **templates:** Add Kathmandu Durbar New Year 2027 template under Festivals (2c06f0e)

### Changed

- **templates:** Shorten menu label to Share as template (221ef38)
- **templates:** Remove top-left logo badge from New Year template (59ba3da)

### Fixed

- **theme:** Use theme colors in update changelog dialog for dark mode (f9eda21)
- **home:** Keep light-mode crimson hero palette and dark plus icon in dark mode (287de3e)

## [0.9.1] - 2026-12-29

### Added

- **home:** Add Start from sheet with Blank design and matching templates (75a012d)
- **elements:** Match NPL logos on npl, league, and cricket queries (50c3e91)
- **elements:** Redesign main search bar and tabbed results (301b784)
- **charts:** Add 19 searchable customizable chart types in 5 categories (bbd318e)
- **elements:** Replace Gradients with fade and scrim overlays (50bcf7c)
- **elements:** Add 14 searchable gradient presets inside Graphics (7d978b9)
- **elements:** Add Social Media icons row inside Graphics (774aefe)
- **elements:** Add Graphics category with logos and flags rows (606fb87)
- **frames:** Add Recently used row inside Frames view (ba64298)
- **elements:** Add Canva-style photo Frames with 4 categories (e1135a2)
- **mockups:** Render Canva-style placeholder inside mockup previews (4c79ae1)
- **elements:** Organize Mockups into recents, Smartphone, and Laptop rows (90aa620)
- **home:** Update Start designing preset names and dimensions (bb8422e)
- **elements:** Upgrade Browse categories to 3D stacked squircle grid (76d2a3c)
- **elements:** Add recent, recommended, and trending feeds to Photos (87ef16c)
- **elements:** Move all shapes under Shapes category with 15 horizontal rows (64253f6)
- **mockups:** Add compressed MacBook Pro desk mockup (3b30120)
- **mockups:** Add compressed iPhone 16 Pro office mockup (00a3c72)
- **mockups:** Add iPhone 16 Pro desk mockup with perspective warp (d6f4cf7)

### Changed

- **home:** Route Start from Templates to Templates screen search filter (1271615)
- **elements:** Remove photo chips and attribution for cleaner search bar (ba6fab7)
- **elements:** Remove inline Grids strip from Elements home (4312a4c)
- **editor:** Default newly inserted shapes to black (fe3875b)

### Fixed

- **elements:** Align Graphics search grid, tab underline, and card highlight (261dd5b)
- **frames:** Prevent placeholder and laptop lid collapse (a41405b)

### Performance

- **mockups:** Compress mockup overlays to WebP (11.2 MB to 152 KB) (51d66c1)

### Documentation

- **taste:** Save Browse categories 3D icon prompt style (bebe14f)

## [0.9.0] - 2026-12-29

### Added

- **theme:** Adapt canvas editor panels, strips, and popups for dark mode (575e585)
- **theme:** Add local-only Light/Dark/System mode with Appearance picker (8fc68e8)
- **editor:** Redesign Find and replace text subview to match reference (f8a1b41)
- **editor:** Display version history as a relative-time timeline (001179c)
- **editor:** Add Editing/Viewing mode toggle to canvas More menu (e2894c3)
- **editor:** Add Star and Help rows to canvas More menu (d988baf)
- **editor:** Redesign canvas More menu as Canva-style bottom sheet (aced5ae)

### Changed

- **theme:** Match Canva near-black canvas stage and seamless bottom bar (282ce55)
- **editor:** Use Save to favorites heart row instead of Star (651ed32)
- **editor:** Show filled Tabler icons on active bottom bar tool (8904eb0)
- **editor:** Use white pill behind active bottom bar icon (16e81b1)
- **icons:** Replace lucide_icons_flutter with tabler_icons_plus (7ca8565)
- **icons:** Swap mismatched and duplicate Lucide icons for accurate matches (7fbe7e1)
- **editor:** Use undo2 and redo2 icons to match pixel eraser (debd9c1)

### Fixed

- **theme:** Use dark frosted surface for bottom dock in dark mode (bcd0d4d)
- **theme:** Use theme surface for Camera roll tiles in dark mode (fd89cd7)
- **theme:** Use dark stage veil around artboard in dark mode (eaed269)
- **theme:** Use theme surface for docked Elements sheet and photo tiles (c10733f)
- **editor:** Remove draft title from canvas top bar (4aa15cb)

## [0.8.0] - 2026-12-28

### Added

- **editor:** Scale text font size when resizing from corner handles (3a2c352)
- **brand:** Upgrade Brand Kit to multi-kit Canva-level system (3b44b61)
- **editor:** Match Color swatch strip and toggle flow to Font (3ff1375)
- **editor:** Add docked Brand tool to the canvas bottom bar (c0c69e6)
- **charts:** Add bar, horizontal bar, and pie chart elements with editor (f4c77c1)
- **export:** Add PDF print crop marks and SVG vector export (b5bc05a)
- **brand:** Add local Brand Kit store, editor page, and picker colors (900f5e9)
- **editor:** Add undoable Resize Design smart reflow (a9bc039)
- **elements:** Add Wikipedia portrait search ahead of Openverse (547dc22)
- **mockups:** Add a tap-to-fill photo slot inside the phone screen (1018b3f)
- **editor:** Insert mockups on the canvas as overlay elements (b445a89)
- **editor:** Add offline iPhone 18 Pro Max mockup scene (267a6bc)

### Changed

- **editor:** Polish canvas chrome, handles, guides, and shadows to match Canva (d03bb26)
- **editor:** Move black rotate handle below and hide handle dots while resizing (bfdb178)
- **brand:** Remove boxy cards for clean borderless Canva layout (ad0a4d7)
- **elements:** Move mockups into the Elements sheet (bb221d6)
- **elements:** Enlarge recently used tiles and category cards (99ef49d)

### Fixed

- **editor:** Fix rotated/clamped resize, action pill overlap, and crop chrome (d284852)
- **color:** Unify color picker behavior, swatches, and live preview (59abd52)
- **photos:** Bypass Openverse 424 thumb proxy and handle 429 rate limits (865c905)
- **mockups:** Guard locked taps, omit export prompt, and include in search (1374eb4)
- **mockups:** Open the photo picker when an empty mockup is added or tapped (38e3245)
- **export:** Skip gallery save where the plugin is unavailable (aff352d)
- **previews:** Render gradient and photo backgrounds in draft previews (ccdfe7a)
- **editor:** Ease Elements panel slide so the selection pill stays aligned (805e584)
- **editor:** Close Elements sheet after adding so selection bar shows (a8427f0)

### Maintenance

- **assets:** Add mockups asset folder for the upcoming mockup tool (bbec001)

## [0.7.1] - 2026-12-26

### Added

- **updater:** Prompt on every app open and snooze Later for 5h (09fa8bf)
- **editor:** Polish BG removal scan and reveal animation (47853ff)
- **editor:** Fit image tool sheets, remove Done ticks, inline Flip (689c616)
- **editor:** Smooth tab, pill, and docked sheet transitions (ca2a45a)
- **editor:** Categorize text effects into compact tabbed sheet (6170523)
- **editor:** Render nudge arrows inline above selection bar (5d7e2d9)
- **editor:** Move transparency slider inline and remove blend mode UI (51f0a30)
- **editor:** Render 1-2 slider contextual tabs inline above selection bar (2a21818)
- **editor:** Render inline floating font picker strip above selection bar (8c7cf81)
- **editor:** Dock all canvas popups above pure-white bottom bar (cc4bdd5)
- **editor:** Unify all canvas popups to exact Elements panel height (5cc1574)
- **editor:** Redesign text contextual toolbar and sheets (73c9650)
- **editor:** Open text popup with font search and default styles (ac8ade8)

### Changed

- **editor:** Center Text styles and Advanced sheet titles (2475fc9)
- **editor:** Fit format sheet to content with white active buttons (32e1a3f)
- **editor:** Fit position sheet to content and remove done tick (003a27a)
- **editor:** Simplify font picker header and bold section labels (1c458af)
- **editor:** Set canvas stage and bottom bar background to #f3f4f7 (21bb203)
- **elements:** Tighten top spacing and shrink panel resting height (9f12125)
- **elements:** Shrink Browse categories tiles to compact 60x60 size (0cef2d1)

### Fixed

- **editor:** Restrict docked popup and white bar to main canvas menu (c3453a9)

## [0.7.0] - 2026-12-25

### Added

- **search:** Rotate helpful search tips inside search bars (a3c5a57)
- **search:** Add Nepali synonyms, fuzzy matching, recent searches, elements, and filter pills (3a922ee)
- **search:** Search inline on Home and rank template results in a grid (4910ff7)
- **templates:** Add descriptive names, hidden color tags, and token search (bf69d79)
- **drafts:** Default non-template designs to Untitled Design and use template name (26d1aa9)
- **editor:** Rename inline in canvas header and view options, remove version history (a90b248)
- **drafts:** Update edited time labels in real time with smooth transition (ce8f192)
- **drafts:** Edit name inline next to title in options sheet (8d2ccba)
- **drafts:** Add Rename in draft options menu and editor header (7944bc9)
- **drafts:** Show only title and relative edited time on recent cards (e655b39)
- **library:** Show preview-only saved templates with more sheet (f44c3ed)
- **home:** Show preview-only template cards with more sheet (f71a7c7)
- **templates:** Show preview-only cards with Canva-style more sheet (c5626f4)
- **editor:** Show Templates sheet as a 2-column grid (0eb123f)
- **editor:** Fit canvas above all modal editor sheets (f265123)
- **editor:** Fit canvas above open Elements sheet like Canva (e8e9a98)
- **elements:** Add 21 normalized LaLiga SVG logos (349bc15)
- **elements:** Add LaLiga category with asset auto-discovery (fdd7724)
- **elements:** Add 21 normalized Premier League SVG logos (067e431)
- **elements:** Add Premier League category with asset auto-discovery (7c61d3a)
- **elements:** Add 278 SVG flags with popular countries first (7ab3e75)
- **elements:** Add Flags category with asset auto-discovery (67e7e80)
- **elements:** Add 8 optimized NPL team logos as WebP (afdc1e7)
- **elements:** Add NPL Logos category with asset auto-discovery (b456870)
- **home:** Use Instagram icon card and add custom size units (1db4ad4)
- **templates:** Save favorite templates and show them in Library (46bdf6a)
- **icons:** Unify all UI icons on lucide_icons_flutter (bcc9f0c)
- **updater:** Combine release notes across skipped versions (8937e66)

### Changed

- **search:** Match pill search bar on Templates and Library (b6941a0)
- **home:** Widen and modernize search bar as a floating pill (32dd611)
- **drafts:** Use borderless inline rename with neutral selection highlight (4c0c740)
- **templates:** Polish options sheet with pure white, black ink, and filled heart (843d27e)
- **editor:** Show preview-only cards and hide count in Templates sheet (5d382d7)
- **elements:** Move NPL Logos to section matching Shapes and Grids (8dfcc2f)
- **drafts:** Use compact translucent circle for options button (aa6e611)
- **templates:** Use compact translucent circle for favorite button (0416f99)

### Fixed

- **search:** Smooth rotating hint transition with staggered fade and glide (bcdd47f)
- **elements:** Convert 3 gradient Premier League SVGs to WebP (db12833)
- **elements:** Fix Sudurpaschim Royals logo filename typo (d064730)
- **ui:** Switch custom size dialog background to white (d1e4293)
- **ui:** Give custom size dialog a black spacious layout (5585187)
- **templates:** Keep card still when tapping favorite button (2fa4806)
- **home:** Align Recently opened preview flush with title and header (7714c5e)
- **icons:** Use distinct Lucide icons for eraser, filters, and position (a2f9b3e)

### Performance

- **editor:** Drive canvas and Elements sheet with critically damped spring (7091651)
- **editor:** GPU-compose canvas sheet inset transition (3238db8)

### Documentation

- **brain:** Record commit-locally preference (86e47a0)

### Maintenance

- **elements:** Remove Text & stickers section from sheet (d4de6c5)
- **elements:** Remove oversized Sevilla and Getafe SVGs (652759a)
- **elements:** Keep only 30 popular country flags (ec0653a)

## [0.6.2] - 2026-12-25

### Fixed

- **text:** Prevent stale blur callback from closing reopened inline edit (09c609f)
- **grids:** Assign fresh gridId when duplicating a single grid element (675d4bd)
- **android:** Catch missing install-unknown-apps Settings activity (c26756c)
- **history:** Detect extraPages changes and guard corrupt snapshots (d5e17b9)
- **gallery:** Avoid clearing pagination flag for a newly selected album (1e80d29)
- **updater:** Clean partial APKs and handle install permission prompt (5197d34)
- **eraser:** Dispose codec/images reliably and check mounted after IO (4319aa9)
- **export:** Guard mounted state during multi-page export loop (448d98c)
- **history:** Restore all pages when reverting from version history (4cb442d)

## [0.6.1] - 2026-12-25

### Fixed

- **updater:** Format release notes cleanly and support stable CI signing (dd9660f)

## [0.6.0] - 2026-12-25

### Added

- **editor:** Add layer blend modes with zero-cost normal path (3752f08)
- **text:** Add curved arc text painter and Curve slider (4b9a67b)
- **editor:** Show live rotation angle badge while rotating elements (3bb0ab7)
- **pages:** Redesign overview grid and require full magnetic pull to add page (4397b69)
- **export:** Add multi-page PDF export and page selector (11c0095)
- **editor:** Add Copy/Paste style and one-tap Tidy up alignment (db6b079)
- **text:** Add bullet/numbered lists and one-tap effect presets (175001b)
- **color:** Add document colors row and canvas eyedropper (15fc13e)
- **editor:** Add font picker search, style filters, and recent fonts (b8a6dce)
- **templates:** Add Black and White Monochrome CV resume template (04f0f98)
- **fonts:** Add Tinos (metric-compatible Times New Roman stand-in) (c63cca6)
- **fonts:** Bundle popular Latin fonts, display faces and script styles (23d0c71)
- **templates:** Name the resume template for search and ellipsize names (f457dce)
- **templates:** Add Resume Template 1 (serif single-column resume) (9571dba)

### Changed

- **pages:** Extract pure CanvasPageOps with unit tests (a1ce42e)
- **editor:** Extract CanvasHistoryController and add unit tests (e405f82)
- **color:** Split painters and knobs from color_picker_sheet (5d5819e)
- **home:** Split header and cards from home_screen (1fc3a24)
- **editor:** Split handles and renderers from element_view (1ca8e05)
- **export:** Split settings cards and controls from export_sheet (ee6216a)
- **more:** Split headers and sub-pages out of more_screen (4d3268e)
- **editor:** Split actions, pages, and export/options from canvas_screen (6077144)
- **editor:** Split selection and tool sheets from canvas_screen (35da6f4)
- **editor:** Split canvas_screen helpers and widgets into focused files (299baf0)
- **editor:** Drop the BG color entry from the canvas bottom bar (f06f7be)

### Fixed

- **editor:** Fix More actions grid, Lock icon, pill overlap, and edge handles (86153d2)
- **pages:** Prevent bottom pill overflow and add overview goldens (2131821)
- **nav:** Shrink bottom bar icon size and use lighter regular strokes (b505144)
- **library:** Open gallery picker from empty state Create a design button (c64b3b4)

### Performance

- **library:** Cache sorted drafts to avoid re-sorting on search input (50e8f3f)
- **preview:** Isolate preview repaints and skip opaque Opacity wrappers (ac5b114)
- **images:** Cap decoded image widths for tiles and network photos (4639d95)

### Documentation

- **changelog:** Update Unreleased notes from conventional commits (cf32e5d)
- **brain:** Sync facts and decision log with v0.5.0 and recent changes (b1b2752)

### Maintenance

- **preview:** Add golden snapshot test for DesignPreview shapes (a518ec7)
- **android:** Resolve Gradle deps via GCS Maven Central mirror and cache ~/.gradle (4ab9f4e)

## [0.5.0] - 2026-12-24

### Added

- **color:** Show each extracted photo color as Color 1, Color 2... (01a43f1)
- **color:** Extract photo colors and suggest across all color pickers (7e05aea)
- **image:** Add reusable 14-tool image editing suite (06366c0)
- **editor:** Dock contextual panels above bottom bar with active state (962f3c2)
- **ui:** Replace sliders with custom Canva-inspired SajiloSlider (86b7b81)
- **grids:** Select whole grid on insert and first tap, slot on second tap (28aefd3)
- **grids:** Add whole-grid resize, 0-100 spacing slider, remove delete from spacing (10dcdea)
- **grids:** Direct Canva-style grids with locked slots and spacing control (365ffad)
- **branding:** Update launcher icons and animated crimson splash screen (4862034)
- **elements:** Use custom 512px art tiles for Shapes, Photos, and Grids (901e2b0)
- **editor:** Anchor View options popover below header more button (155a9e7)
- **editor:** Redesign View options menu as modern bottom sheet (db86b2b)
- **share:** Render 20 bundled social SVG logos with flutter_svg (300f2b5)
- **export:** Stronger PDF compression, PDF icon, and modern download UI (f50a69c)
- **export:** Redesign download sheet with file type picker and black CTA (d014152)
- **editor:** Add searchable social share sheet with bottom download button (48afe39)
- **editor:** Move undo/redo left, add quick download and complete sheet (c95b804)
- **editor:** Add whole-canvas selection, multi-page swipe, and pages overview (23cb2a5)
- **editor:** Make element drags buttery smooth and allow pasteboard bleed (0feebfc)
- **editor:** Hide undo and redo until history exists (58c0cb1)
- **editor:** Redesign canvas screen with red gradient header (116150e)
- **gallery:** Add custom Camera roll sheet for + and editor tool (c2d390a)
- **fonts:** Add live custom preview text in My fonts (b21b0f8)
- **ui:** Share EmptyStateView across all empty and no-match views (8535d54)
- **more:** Add empty-state illustrations for Trash and My uploads (9cd3a3c)
- **more:** Match sub-pages to Templates morphing header and grid (eaf9e21)
- **more:** Open dedicated pages and add update check in About (a8dd373)
- **more:** Add minimalist menu with assets, trash, and support (251a968)
- **library:** Unify draft options button/sheet and add search header (5e5bab6)
- **nav:** Move drafts into Library and replace Drafts tab with More (414cb89)
- **home:** Morph SajiloDesign wordmark into pinned header on scroll (af6d009)
- **templates:** Morph large title and search into pinned header (b15191d)
- **templates:** Show compact header with search button on scroll (fb9ed09)
- **templates:** Redesign tab with Phosphor search, categories, and rails (79b3dbf)
- **home:** Reorder sections and unify plain See all links (947cc90)
- **home:** Open draft actions sheet with download, copy, and delete (5ad36a4)
- **home:** Redesign recent drafts as a horizontal preview rail (14b74c9)
- **home:** Redesign categories and quick sizes as image strips (820a4ed)

### Changed

- **editor:** Widen contextual bar spacing and use specific image icons (eb2fd8b)
- Revert "feat(editor): dock contextual panels above bottom bar with active state" (de0f7c0)
- **ui:** Match SajiloSlider to reference with brand red (8f02f00)
- **ui:** Unify all sliders on liquid_glass_widgets GlassSlider (55a73f3)
- **media:** Reuse CameraRollSheet for all photo picking (6e310ad)
- **elements:** Switch category tiles to full-bleed Canva-style JPGs (689ec8f)
- **editor:** Refine View options popover alignment, weights, and toggles (80df36f)
- **share:** Make bottom download button black with white text (b138c8b)
- **editor:** Blend bottom toolbar with stage and lift padding (c04dd3f)
- **more:** Showcase empty-state illustrations with halo and motion (7bce165)
- **ui:** Remove all SnackBar toasts and align More with app design (f78015a)
- **templates:** Drive compact header transition from scroll offset (398363c)
- **home:** Remove category count badge from section header (18a36e2)

### Fixed

- **elements:** Replace GlassSearchBar with TextField and Phosphor icon (fd4abe0)
- **grids:** Clamp placeholder cloud width for narrow recent tiles (21ff117)
- **share:** Clean 4-column grid, single handle, and Android installed-app filtering (a2d25bf)
- **more:** Wrap About sheet body in Material for InkWell (4e87c0f)
- **templates:** Stop search bar from overlapping title in header (65d92e2)

### Performance

- **templates:** Eliminate scroll jitter in compact header transition (dc07f34)

### Documentation

- **agents:** Require updating brain/ when new facts or decisions arise (0517b33)
- **brain:** Record redesign decisions, navigation, and toast ban (59631b3)

### Maintenance

- **repo:** Ignore local agent skill and drop stray root images (91d122f)

## [0.4.0] - 2026-12-23

### Added

- **editor:** Camera roll opens the gallery; camera tile in uploads (b40030f)
- **editor:** Searchable uploads sheet with file upload (ea2b43a)
- **editor:** Redesign Position as Arrange / Align / Advanced tabs (736a2a4)
- **editor:** Add a dedicated Nudge panel (c82d6e2)
- **shapes:** Add a Corners panel for rounding and side count (5106241)
- **editor:** Give the transparency sheet a 0-100 scale and steppers (34f47d9)
- **shapes:** Add Stroke color to the contextual bar (281c187)
- **shapes:** Trim the Style panel to stroke pattern and weight (47cc9c5)
- **shapes:** Give shapes their own Style action in the menu (b0103d7)
- **shapes:** Add stroke styles with a Style panel (6603763)
- **editor:** Pan element bottom edge above panels; no dimming over color picker (a36ccb0)
- **editor:** Canva color flow — quick swatch strip above bar, compact gradient tab (5bd97b1)
- **editor:** Canva-style color picker with live preview, alpha slider and gradient styles (6c22a7b)
- **editor:** Pan the selection above contextual panels so the canvas stays visible (Canva behavior) (377170b)
- **editor:** Floating Canva-style contextual bar with labels, color swatch and raised Done circle (e326a5f)
- **editor:** Canva-style icon-only contextual bottom bar and tap-canvas-to-deselect (da39ebb)
- **theme:** Replace red accent with neutral ink so no icon or control renders red (eb7abb5)
- **editor:** Redesign selection more sheet as labeled action grid with neutral icons (845ff01)
- **editor:** Canva-style selection pill and element-specific bottom bar (2a23329)
- **elements:** Grab handle drags to expand and dismiss the panel (4cb5db5)
- **elements:** Panel expands over the canvas like Canva (93d4879)
- **elements:** Swipe the inline panel down to dismiss it (835f818)
- **elements:** Open as inline panel above the toolbar so it stays visible (9c75ac6)
- **editor:** Local version history with restore (4c0797d)
- **grids:** Choose spacing and corner radius when adding a grid (8d79034)
- **shapes:** Fill toggle and shadows for shapes and images (7902331)
- **images:** Crop by panning and zooming inside the frame (95abf40)
- **editor:** Multi-select, grouping, and grouped moves (813b72f)
- **background:** Background photo plus color/gradient sheet (2374bb2)
- **canvas:** Element smart guides, rulers, grid and margin overlays (f8bf974)
- **layers:** Thumbnails and renameable layers (03eeaaf)
- **editor:** Edge resize handles, 15° rotation snapping, numeric position fields (b6fb279)
- **images:** Filter presets, saturation, temperature, tint, vignette, duotone (207d14c)
- **text:** Outline, shadow controls, decoration, vertical align, word spacing (9bc7867)
- **editor:** Full color picker with gradients for elements and background (011d77f)
- **editor:** Resize from every corner, show size readout, and pinch to zoom/rotate (35007c4)

### Changed

- **editor:** Move the layers sheet out of canvas_screen (eeb4f7c)
- **editor:** Move editor sheets out of canvas_screen (0d2845c)
- **storage:** Save drafts and versions as JSON files (70ae5d9)
- **editor:** Split canvas helpers into their own files (d71440c)
- **editor:** Unify selection actions and share one color flow (4e43f98)
- **theme:** Remove the unreachable dark theme (aee67d1)
- **paint:** Share checkerboard and dashed-path helpers (b306935)
- **storage:** Keep each draft and version under its own key (d74caa5)
- **model:** Copy EditorElement through its JSON form (5c64e9e)
- **editor:** Lay the Nudge arrows out in one row (6a349ef)
- **editor:** Share one slider design across every panel (3625f02)
- **editor:** Give Stroke color and Transparency their own glyphs (ec58758)
- **shapes:** Use a stroke-pattern icon for the Style action (2eff395)
- **widgets:** Drop unused GlassSurface tint and shadow parameters (3d526d9)
- **editor:** Tighten color picker spacing (8e5dbd2)
- **editor:** Drop tooltips from color mode toggle pills (11cec19)
- **editor:** Lighter labels and tighter spacing in contextual bar (7067ceb)
- **editor:** Pure black icons and labels in the main tool row (8f857d7)
- **editor:** Pure black icons in the contextual bottom bar (4644382)
- Revert "feat(theme): replace red accent with neutral ink so no icon or control renders red" (bad5252)
- Revert "docs(changelog): note neutral accent" (461d3da)
- **editor:** Drop the delete toast; undo stays on the toolbar (5dbf89b)
- **section-header:** Make the See all action black instead of the seed red (c220a4b)
- **elements:** Rounded top corners and grab handle on the panel (2ce3f1c)
- **elements:** Nudge search bar below the sheet drag handle (1695a5d)
- **elements:** Remove close button; dismiss by drag or tap-outside (ca30c38)
- **elements:** Drop sheet title so the search bar sits at the top (3b2900a)

### Fixed

- **theme:** Use a ripple splash on web (b75f34c)
- **theme:** Fall back to bundled Noto for missing glyphs (04a70cc)
- **storage:** Keep file documents in memory on web (77c6e8d)
- **drafts:** Build draft cards lazily and show the edit date (2608b68)
- **library:** Add upload cleanup and stop sync file checks (c051367)
- **position:** Apply typed fields when the sheet is dismissed (20fa0c8)
- **export:** Honour the requested export resolution (ee663d9)
- **editor:** Make panels hug their content instead of filling the screen (b19ae12)
- **editor:** Step transparency by exactly 1% per tap (057a01d)
- **editor:** Stop panning and cropping the canvas when panels open (9cd5844)
- **editor:** Stop dimming the canvas while edit sheets are open (fdcdf7c)
- **export:** Keep cutouts upright and read pixel buffers safely (0134d9c)
- **editor:** Handle empty selection-bar action lists (7382dbf)
- **export:** Show progress on the button that was tapped (fce3796)
- **editor:** Sync the hex field when switching gradient stop (12cfb1e)
- **updater:** Dismiss the download dialog exactly once (c49ff1e)
- **shell:** Harden draft dialog and duplicate flows (ab6f8a9)
- **storage:** Stop local stores from clobbering each other (1c4da82)
- **editor:** Guard sheet callbacks against unmount after await (e0b2ffb)
- **editor:** Keep the inline elements sheet attached across rebuilds (ffcac26)
- **editor:** Guard setState after await in color picker and rename paths (d846d67)
- **editor:** Hide gradient styles for backgrounds, show active stop in hex pill (30391ce)
- **editor:** Revert live color preview on cancel, single undo step on Done, unstack More-sheet panels, gradient text (10aa0e5)
- **editor:** Revert canvas refit; float swatch strip over canvas so layout never shifts (25d55c0)
- **editor:** Fit canvas to actual slot so panels rescale it instead of clipping (1c611b4)
- **editor:** Pin picker check button top-right, clamp knobs, tighten sheet height (cca3075)
- **editor:** Alpha slider checker order, hex pill styling and lighter picker scrim (ed15132)
- **editor:** Snapshot shape paint properties so color edits repaint without resizing (e5fca55)
- **editor:** Repaint shapes when color or geometry changes; elements are mutated in place (c4d5a00)
- **ui:** Neutralize red icons app-wide while keeping the red accent for text and buttons (7ef06b1)
- **editor:** Own align-sheet controllers in a State so they outlive the close animation (15b39a7)
- **editor:** Wrap pill sheets in Material so sliders render (2215737)
- **elements:** Drive the grab handle via jumpTo so the content stays single-scroll (846b378)
- **elements:** Stop sheet collapse below search bar height to avoid overflow (5fde678)
- **splash:** Scale brand lockup in narrow viewports so it never overflows (5328a2f)

### Performance

- **app:** Use fade-through route transitions (1bf3c68)
- **export:** Encode JPEG off the UI isolate (5a75768)
- **preview:** Decode images at display size (196bd76)
- **editor:** Repaint each element on its own layer (3643cfd)
- **io:** List uploads asynchronously (fe38b80)
- **editor:** Only rebuild when snap guides change (9d97037)
- **editor:** Let snapping skip the moving element's own rect (20f719f)

### Documentation

- **brain:** Record staying on pure Flutter (f4c31ab)
- **changelog:** Note Position panel redesign (3b1d1c9)
- **changelog:** Note compact fitted sheets (a49a66e)
- **changelog:** Note compact Nudge row (159285b)
- **changelog:** Note Nudge panel (3bb7352)
- **changelog:** Note shared slider design (0083b12)
- **changelog:** Note custom bar glyphs (0f17a06)
- **changelog:** Note Style icon change (d59963b)
- **changelog:** Note shape Corners panel (b4f4a67)
- **changelog:** Note per-percent transparency steps (a0969dc)
- **changelog:** Note transparency scale and steppers (5cf31c2)
- **changelog:** Note Stroke color bar action (f981dfd)
- **changelog:** Note fixed canvas pan on sheet open (6ea1adb)
- **changelog:** Note undimmed editor sheets (c307c89)
- **changelog:** Note trimmed shape Style panel (76b3bbb)
- **changelog:** Note shape Style menu action (f30d893)
- **changelog:** Note shape stroke styles (02e489b)
- **changelog:** Note audit bugfixes (3cf69dc)
- **changelog:** Note mounted guards (944b92f)
- **changelog:** Note picker bugfixes (ff43f47)
- **changelog:** Note bug-hunt fixes (7335881)
- **changelog:** Note strip overlay fix (c47ce17)
- **changelog:** Note canvas fit fix (8368ec0)
- **changelog:** Note pan and scrim changes (7195c83)
- **changelog:** Note picker spacing (c71ab72)
- **changelog:** Note picker fixes (e824fdb)
- **changelog:** Note color flow rework (b3d2f2c)
- **changelog:** Note toggle polish (0143b24)
- **changelog:** Note picker polish (d4fe11f)
- **changelog:** Note color picker redesign (3bccb24)
- **changelog:** Note selection panning above panels (e236f70)
- **changelog:** Note shape color repaint fix (ba8a398)
- **changelog:** Note shape repaint fix (4c2d750)
- **changelog:** Note contextual bar refinement (a5d77ba)
- **changelog:** Note floating contextual bar (5e1ce43)
- **changelog:** Note tool row color (88d29f7)
- **changelog:** Note contextual bar icon color (bc5fa8c)
- **changelog:** Note contextual bar redesign (c7db72e)
- **changelog:** Note icon color fix (dd49578)
- **changelog:** Note neutral accent (0ee1a43)
- **changelog:** Note more-sheet redesign (97260b6)
- **changelog:** Note align sheet controller fix (0be7b28)
- **changelog:** Note slider material fix (77bc45a)
- **changelog:** Note selection pill and contextual bottom bar (20fcffd)
- **changelog:** Note handle scroll fix (17e6499)
- **changelog:** Note draggable handle (18ba911)
- **changelog:** Note expandable elements panel (d36a10a)
- **changelog:** Note delete toast removal (a1f94c0)
- **changelog:** Note See all color change (220f037)
- **changelog:** Note panel handle styling (8584b9f)
- **changelog:** Note elements panel min height fix (b339cc1)
- **changelog:** Note elements panel swipe dismiss (1e8e64c)
- **changelog:** Note inline elements panel (68b381c)
- **changelog:** Note elements search bar spacing (f634a2d)
- **changelog:** Note elements close button removal (b4da8e3)
- **changelog:** Note elements sheet title removal (90d88a5)
- **changelog:** Note splash overflow fix under Unreleased (1ba3870)
- **brain:** Record the editor depth added (369ce40)

### Maintenance

- **deps:** Drop cupertino_icons (88120e4)
- Cover audit regressions for stores, sheets and bars (3119635)

## [0.3.0] - 2026-12-20

### Added

- **drafts:** Add custom canvas size, rename, and duplicate (fe76eb4)
- **export:** Add single-page printable PDF 1.4 export (bb6df04)
- **editor:** Add text styles, image effects, borders, nudge, haptics, and slot-fill (6ac8ad9)
- **templates:** Add Marriage Invitation 3 envelope cover layout (7e3f472)
- **templates:** Add Marriage Invitation 2 crimson gold layout (8df6e1e)
- **fonts:** Bundle 6 more Devanagari fonts for Nepali designs (6eb6adb)
- **templates:** Add Marriage Invitation 1 with extracted maroon ornaments (773bf78)
- **templates:** Add Marriage Invitation category (674c61e)
- **editor:** Add offline U2-Net-P background removal (8154c34)
- **elements:** Add Canva-style Elements hub with search, recents, shapes, grids, and photo search (c81a1e9)
- **templates:** Wire news_8_bg.jpeg into News Template 8 (a9faa62)
- **templates:** Add Sports Template 1 record card layout (349fb11)
- **templates:** Add News Template 7 headline badge layout (1df599c)
- **templates:** Add News Template 6 landscape quote layout (606d7f0)

### Changed

- **templates:** Refine Marriage Invitation 1 Devanagari font pairing (2080955)
- **editor:** Extract EditorBottomBar, SelectionActions, and ExportSheet (59da91c)
- **elements:** Split ElementsSheet tiles and photo search view (bed4f1c)
- **templates:** Split news templates into lib/data/templates/ (75f3f87)
- **widgets:** Extract shared ElementImage, SectionHeader, and EditorShapePainter (9903b4f)
- **templates:** Move Sports Template 1 to News Template 8 (87b0281)

### Fixed

- **editor:** Resolve undo, preview, upload, and inline-edit bugs (b811034)
- **ui:** Wrap GlassScaffold in Scaffold so SnackBars work (f6149f2)
- **templates:** Use news_4_bg.jpg and placeholder copy for News Template 6 (ae6e850)

### Performance

- **assets:** Compress news template images (3.6 MB to 1.2 MB) (5ffb2df)
- **android:** Use Play services LiteRT runtime to shrink APK (b81f3da)

### Documentation

- **readme:** Upgrade README to open-source project standard (100e169)

### Maintenance

- **license:** Switch project license from MIT to GPL-3.0-only (ef261f0)
- **templates:** Update placeholder phone number to 9811111111 (7d3a1d6)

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

[0.9.7]: https://github.com/st4nz/SajiloDesign/releases/tag/v0.9.7
[0.9.6]: https://github.com/st4nz/SajiloDesign/releases/tag/v0.9.6
[0.9.5]: https://github.com/st4nz/SajiloDesign/releases/tag/v0.9.5
[0.9.4]: https://github.com/st4nz/SajiloDesign/releases/tag/v0.9.4
[0.9.3]: https://github.com/st4nz/SajiloDesign/releases/tag/v0.9.3
[0.9.2]: https://github.com/st4nz/SajiloDesign/releases/tag/v0.9.2
[0.9.1]: https://github.com/st4nz/SajiloDesign/releases/tag/v0.9.1
[0.9.0]: https://github.com/st4nz/SajiloDesign/releases/tag/v0.9.0
[0.8.0]: https://github.com/st4nz/SajiloDesign/releases/tag/v0.8.0
[0.7.1]: https://github.com/st4nz/SajiloDesign/releases/tag/v0.7.1
[0.7.0]: https://github.com/st4nz/SajiloDesign/releases/tag/v0.7.0
[0.6.2]: https://github.com/st4nz/SajiloDesign/releases/tag/v0.6.2
[0.6.1]: https://github.com/st4nz/SajiloDesign/releases/tag/v0.6.1
[0.6.0]: https://github.com/st4nz/SajiloDesign/releases/tag/v0.6.0
[0.5.0]: https://github.com/st4nz/SajiloDesign/releases/tag/v0.5.0
[0.4.0]: https://github.com/st4nz/SajiloDesign/releases/tag/v0.4.0
[0.3.0]: https://github.com/st4nz/SajiloDesign/releases/tag/v0.3.0
[0.2.0]: https://github.com/st4nz/SajiloDesign/releases/tag/v0.2.0
[0.1.0]: https://github.com/st4nz/SajiloDesign/releases/tag/v0.1.0
