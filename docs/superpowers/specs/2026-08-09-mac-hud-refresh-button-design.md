# Mac HUD refresh button — Design

**Date:** 2026-08-09  
**Status:** Approved for planning  
**Scope:** Icon button on the GraffitiMac random-spray HUD that fetches another spray (same as menu Show spray)

## Goal

Let the user request another random spray from the HUD itself via a top-right refresh control, without opening the status menu.

## Behavior

- Icon-only `NSButton` using SF Symbol `arrow.trianglehead.2.clockwise.rotate.90`.
- Placement: top-right of the spray HUD chrome, inset by existing `hudPadding`.
- Appearance: unbordered inline control; content tint ~0.72 white (match Flag); tooltip and accessibility label “Show another spray”.
- Shown on every HUD produced by the random-spray path: successful spray and fetch-error HUD.
- Not shown on the Wall `/add` WebView window.
- Click invokes `onRefresh`, which runs the same path as menu **Show spray** (`showSpray(quietOnFailure: false)`).
- Existing `show` dismisses and rebuilds; no special dismiss animation required.
- Button is a chrome sibling (not on the text view), so it does not trigger click-to-dismiss.
- Flag footer and Flag behavior unchanged.

## Implementation

| File | Change |
|------|--------|
| `mac/GraffitiMac/Sources/HudController.swift` | Add refresh button; optional `onRefresh` callback on `show` / `showError` |
| `mac/GraffitiMac/Sources/AppDelegate.swift` | Pass `onRefresh` that triggers Show spray |

## Out of scope

- Wall `/add` window controls
- Changing auto-dismiss / Keep HUD Until Clicked
- Keyboard shortcut for refresh (menu already has ⌘R)

## Acceptance

- Successful spray HUD shows the refresh icon at top-right; click loads another spray.
- Error HUD (“Couldn't fetch spray…”) also shows refresh; click retries.
- Clicking refresh does not dismiss via the text click gesture alone (panel is replaced by the next `show`).
- Flag still works; Wall window unchanged.
