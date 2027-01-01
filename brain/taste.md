# Taste

What I like, what I don't, and where the project is heading.

## I like

- Small, focused diffs over big rewrites.
- Conventional Commits, one logical change per commit.
- Commit locally after each change; never push until explicitly asked.
- Tests that cover behavior, not implementation details.
- Fast, quiet UI: no spinners where an instant local read works.
- One slider design everywhere: label top-left, current value in a rounded
  box at the top-right, track underneath (optional +/- steppers beside the
  track). Reference: the Transparency sheet, implemented as `EditorSlider`.
- Inside the canvas editor, main menu popups (`Templates`, `Elements`, `Text`,
  `Uploads`, main-bar `Layers`) dock directly above the `#F3F4F7`
  `EditorBottomBar` (matching the `#F3F4F7` canvas stage) so the main bottom
  bar stays visible and tappable. Contextual popups remain modal over the
  floating selection bar. Every canvas popup (main and contextual) matches the
  exact Elements resting height (`kCanvasPopupExtent = 0.48`) and scrolls
  internally. Outside the editor, sheets hug their content up to a max-height
  cap.
- Local-first, offline-first products.
- Documentation that is short and true.
- Canva-style rounded-square pastel preview strips for Home categories and Start designing quick sizes, with labels centered below.
- Minimalist, card-free grouped lists on **More** using black icons, black text, and hairline dividers; dedicated full pages for sub-items (except **About** popup sheet).
- Open, borderless Canva-style layouts (Brand Kit hub, docked Brand panel): separate sections with whitespace and hairline dividers, underline tabs instead of boxy chips, and underline inputs instead of nested bordered cards.
- One consistent floating white rounded-square `•••` button (`DraftOptionsButton`) and fitted solid bottom sheet across Home, Library, and Trash.
- Whenever giving a mockup generation prompt, always include the exact filename and folder path (`assets/mockups/<name>.png`) up front.
- Mockup prompt format: specify exact device model + real-world scale/proportions, natural camera framing matching the reference aspect ratio (`3:4` or `4:3`), RGBA PNG with true 100% transparent alpha screen cutout (`alpha = 0`, no white/color fill, no checkerboard, no glare/icons, bezels/notch/fingers opaque), and realistic studio lighting/props. Always compress saved mockups to WebP (`alpha_q=100`) and fit 4-corner `screenQuad` perspective coordinates.
- Browse category icon style (`assets/elements/<name>.png`): 1:1 square, RGBA PNG with true 100% transparent background (`alpha = 0`, no fill, no checkerboard), centered ~75% frame, minimal 3D glossy Canva-style rounded squircle card with subtle inner glow and depth stacked in front of a slightly rotated translucent pastel back squircle peeking top-right, floating clean 3D emblem inside, no text/watermark. Always compress saved icons to `384×384` WebP (`q=85`, `alpha_q=100`) and display borderless with `BoxFit.contain` and `onSurface` labels.

## I don't like

- Bottom `SnackBar` / toast popups (e.g. "You're on the latest version."). Prefer inline status or `GlassDialog`.

- Cloud requirements for something that can be local.
- Accounts, behavioral analytics, ads, tracking (opt-out anonymous crash + unique-user counts only are OK).
- Speculative abstraction and "just in case" config.
- Red tests committed, or a "fix" that hides a failing test.
- Long commit messages that describe the diff instead of the reason.
- Unrequested files, reports or scaffolds.

## Where this is heading

- Finish the editor: text, photo uploads, shapes, layers.
- High-quality export and share.
- Stay Android-only until the core is solid; iOS/web later if ever.
- Keep it small, open source, and pleasant to use without a login.
