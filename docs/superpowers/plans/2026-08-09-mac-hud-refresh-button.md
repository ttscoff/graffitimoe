# Mac HUD Refresh Button Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a top-right SF Symbol refresh button on the GraffitiMac spray HUD that runs the same path as menu Show spray.

**Architecture:** Optional `onRefresh` closure on `HudController.show` / `showError`, same pattern as `onFlag`. When non-nil, place an icon button on chrome (not the text view). `AppDelegate` passes refresh only for the random-spray success and error paths.

**Tech Stack:** AppKit `NSButton` + SF Symbol, existing `HudController` / `AppDelegate`.

## Global Constraints

- Spec: `docs/superpowers/specs/2026-08-09-mac-hud-refresh-button-design.md`
- Symbol: `arrow.trianglehead.2.clockwise.rotate.90` (fallback `arrow.clockwise` if nil)
- Tooltip / a11y: `Show another spray`
- Tint: `NSColor(calibratedWhite: 0.72, alpha: 1)` (match Flag)
- Show when `onRefresh != nil` (spray success + spray fetch error only)
- Not on Wall `/add` window
- Commit messages: subject + `@new`/`@fixed`/`@changed` with `**bold**` topics

---

## File Structure

```text
mac/GraffitiMac/Sources/HudController.swift
mac/GraffitiMac/Sources/AppDelegate.swift
```

---

### Task 1: Refresh button + wire Show spray

**Files:**
- Modify: `mac/GraffitiMac/Sources/HudController.swift`
- Modify: `mac/GraffitiMac/Sources/AppDelegate.swift`

**Interfaces:**
- `show(..., onFlag: ((Int) -> Void)? = nil, onRefresh: (() -> Void)? = nil)`
- `showError(_ message:, keepUntilClicked:, onRefresh: (() -> Void)? = nil)`
- Produces: chrome-top-right refresh button when `onRefresh != nil`

- [ ] **Step 1: Extend HudController**

1. Add `private var onRefresh: (() -> Void)?`.
2. Add `onRefresh` parameter to `show` and `showError`; store it after dismiss (alongside `onFlag`).
3. After adding the text view (and Flag block), if `onRefresh != nil`, add button:

```swift
let refreshSize: CGFloat = 28
let refresh = NSButton(frame: NSRect(
    x: contentWidth - pad.width - refreshSize,
    y: contentHeight - pad.height - refreshSize,
    width: refreshSize,
    height: refreshSize
))
let symbolName = "arrow.trianglehead.2.clockwise.rotate.90"
let symbol = NSImage(systemSymbolName: symbolName, accessibilityDescription: "Show another spray")
    ?? NSImage(systemSymbolName: "arrow.clockwise", accessibilityDescription: "Show another spray")
refresh.image = symbol
refresh.imagePosition = .imageOnly
refresh.bezelStyle = .inline
refresh.isBordered = false
refresh.contentTintColor = NSColor(calibratedWhite: 0.72, alpha: 1)
refresh.target = self
refresh.action = #selector(handleRefresh)
refresh.toolTip = "Show another spray"
refresh.setAccessibilityLabel("Show another spray")
chrome.addSubview(refresh)
```

4. Add:

```swift
@objc private func handleRefresh() {
    onRefresh?()
}
```

5. In `dismiss`, set `onRefresh = nil`.

- [ ] **Step 2: Wire AppDelegate**

In `showSpray`, pass the same refresh closure for success and error:

```swift
let refresh: () -> Void = { [weak self] in
    Task { await self?.showSpray(quietOnFailure: false) }
}
// success:
hud.show(..., onFlag: { ... }, onRefresh: refresh)
// error:
hud.showError(..., keepUntilClicked: Config.keepHudUntilClicked, onRefresh: refresh)
```

Do **not** pass `onRefresh` for other `showError` call sites (e.g. Login Items).

- [ ] **Step 3: Build**

```bash
xcodebuild -project mac/GraffitiMac/GraffitiMac.xcodeproj -scheme GraffitiMac -configuration Debug build
```

Expected: **BUILD SUCCEEDED**.

- [ ] **Step 4: Commit**

```bash
git add mac/GraffitiMac/Sources/HudController.swift mac/GraffitiMac/Sources/AppDelegate.swift
git commit -m "$(cat <<'EOF'
Add refresh control to the Mac spray HUD.

@new **HUD refresh button** fetches another spray from the top-right of the panel
EOF
)"
```

Strip any auto-added `Co-authored-by: Cursor` trailer if present.

---

## Spec coverage

| Requirement | Task |
|-------------|------|
| SF Symbol top-right | Task 1 |
| Success + error spray HUD | Task 1 Step 2 |
| Same as Show spray | Task 1 Step 2 |
| Not Wall /add | unchanged (no Wall edits) |
| Flag unchanged | Task 1 (separate chrome control) |
