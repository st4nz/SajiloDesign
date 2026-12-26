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
- Inside the canvas editor, every popup docks directly above a pure-white
  `EditorBottomBar` (keeping the bottom bar visible and tappable just like
  Elements), matches the exact resting height of the Elements panel
  (`kCanvasPopupExtent = 0.48` of the editor stage height) — no taller, no
  shorter — and scrolls internally when content exceeds it. Outside the
  editor, sheets hug their content up to a max-height cap.
- Local-first, offline-first products.
- Documentation that is short and true.
- Canva-style rounded-square pastel preview strips for Home categories and Start designing quick sizes, with labels centered below.
- Minimalist, card-free grouped lists on **More** using black icons, black text, and hairline dividers; dedicated full pages for sub-items (except **About** popup sheet).
- One consistent floating white rounded-square `•••` button (`DraftOptionsButton`) and fitted solid bottom sheet across Home, Library, and Trash.

## I don't like

- Bottom `SnackBar` / toast popups (e.g. "You're on the latest version."). Prefer inline status or `GlassDialog`.

- Cloud requirements for something that can be local.
- Accounts, analytics, ads, tracking.
- Speculative abstraction and "just in case" config.
- Red tests committed, or a "fix" that hides a failing test.
- Long commit messages that describe the diff instead of the reason.
- Unrequested files, reports or scaffolds.

## Where this is heading

- Finish the editor: text, photo uploads, shapes, layers.
- High-quality export and share.
- Stay Android-only until the core is solid; iOS/web later if ever.
- Keep it small, open source, and pleasant to use without a login.
