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

## Format for new entries

```
- **YYYY-MM-DD — <decision>.**
  Because <reason>. Alternative considered: <option> (rejected: <why>).
```
