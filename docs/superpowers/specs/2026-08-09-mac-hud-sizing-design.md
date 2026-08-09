# Mac HUD sizing — Design

**Date:** 2026-08-09  
**Status:** Approved for planning  
**Scope:** GraffitiMac spray HUD panel sizing so each spray shows fully without wrapping or scrolling

## Goal

Every `Show spray` (including while a HUD is already open) sizes a fresh panel to that spray’s natural width and height. Typical multi-line ASCII sprays fit without line wrapping or clipping. No scrollbars. Clamp only to the visible screen.

## Problem

- `HudController` clamps content to a fixed `hudMaxSize` (900×560), which chops taller/wider sprays.
- Re-showing a spray while the HUD is open can leave content clipped to a prior size when layout measurement tracks a zero- or stale-width text view (`widthTracksTextView` during natural-size measure).
- Users do not want scrolling; they want the panel large enough to show the spray.

## Behavior

- On each `show`, fully dismiss the current HUD before building a new panel (no reused content view or frame).
- Measure natural text size with TextKit layout that does **not** track the text view width during the measure pass (`widthTracksTextView` off; infinite container width; then apply final width).
- Panel size = measured text bounds + existing padding + Flag footer when shown.
- Keep the existing small minimum size so short error HUDs are not tiny.
- Replace fixed `hudMaxSize` with a per-show maximum derived from `NSScreen.visibleFrame` minus a modest margin (~24–40pt).
- Center placement unchanged (slightly above mid-screen).
- No `NSScrollView`; do not add scrollbars.

## Edge cases

- Spray larger than the screen: clamp to visible frame; content may still clip in that rare case (accepted; no scroll).
- Rapid “Show spray” while a fetch is in flight: last completed fetch wins; each `show` dismisses then rebuilds.
- Error HUDs: same sizing path; Flag footer omitted as today.

## Implementation

| File | Change |
|------|--------|
| `mac/GraffitiMac/Sources/Config.swift` | Drop or repurpose fixed `hudMaxSize`; keep min size / padding / footer constants; optional screen-margin constant |
| `mac/GraffitiMac/Sources/HudController.swift` | Fix measure path; size to content; clamp to screen; ensure clean dismiss-before-rebuild |

## Out of scope

- Font scaling for oversized sprays
- Scrollable HUD content
- Changes to auto-dismiss, Keep HUD Until Clicked, or Flag UI
- Wall WebView window sizing

## Acceptance

- Wide multi-line spray (e.g. ~80-column ASCII wall art at current HUD font) shows without wrapping or clipping on a typical laptop screen.
- With Keep HUD Until Clicked: show a small spray, then Show spray again for a larger one → panel resizes to the new spray; content is not stuck at the first size.
- Short error HUD still appears at least at the minimum size.
- No scrollbars on the spray HUD.
