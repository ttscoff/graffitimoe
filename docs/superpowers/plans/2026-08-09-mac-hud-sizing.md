# Mac HUD Sizing Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Size the GraffitiMac spray HUD to each spray’s natural dimensions (clamped only to the screen) so re-shows and tall/wide sprays are not clipped or wrapped, with no scrollbars.

**Architecture:** Keep borderless `NSPanel` + `NSTextView` layout in `HudController`. Fix the natural-size measure pass so the text container does not track a zero-width text view. Replace fixed `hudMaxSize` with a per-show max from `NSScreen.visibleFrame` minus a 32pt margin. Fully dismiss before each rebuild so geometry never sticks to a prior spray.

**Tech Stack:** AppKit (`NSPanel`, `NSTextView`, `NSLayoutManager`), existing `Config` constants, GraffitiMac Xcode target (no XCTest target today — verify manually).

## Global Constraints

- Spec: `docs/superpowers/specs/2026-08-09-mac-hud-sizing-design.md`
- Screen margin: **32pt** on each side of `visibleFrame`
- Keep existing `hudMinSize` (360×96), padding, footer height, font size
- No `NSScrollView` / scrollbars
- No font scaling
- Do not change auto-dismiss, Keep HUD Until Clicked, or Flag UI behavior
- Commit messages: subject + `@fixed` / `@changed` / `@improved` with `**bold**` topics (user-facing only)

---

## File Structure

```text
mac/GraffitiMac/Sources/Config.swift          — replace hudMaxSize with hudScreenMargin
mac/GraffitiMac/Sources/HudController.swift   — measure path + screen clamp + size math
mac/README.md                                 — optional one-line note if sizing is documented (only if already mentioned)
```

No new files. No test target (none exists for GraffitiMac); acceptance is manual smoke in the running app.

---

### Task 1: Config — screen margin instead of fixed max

**Files:**
- Modify: `mac/GraffitiMac/Sources/Config.swift`

**Interfaces:**
- Remove: `Config.hudMaxSize`
- Add: `Config.hudScreenMargin: CGFloat = 32`
- Unchanged: `hudMinSize`, `hudPadding`, `hudFooterHeight`, `hudFontSize`

- [ ] **Step 1: Update Config.swift**

Replace the `hudMaxSize` line with `hudScreenMargin`:

```swift
static let hudDisplaySeconds: TimeInterval = 5
static let hudFontSize: CGFloat = 17
static let hudPadding = NSSize(width: 28, height: 24)
static let hudFooterHeight: CGFloat = 40
static let hudMinSize = NSSize(width: 360, height: 96)
static let hudScreenMargin: CGFloat = 32
static let hudBackground = NSColor(calibratedWhite: 0.07, alpha: 0.96)
static let hudCornerRadius: CGFloat = 14
```

- [ ] **Step 2: Confirm no other references to `hudMaxSize`**

Run:

```bash
rg 'hudMaxSize' mac/
```

Expected: only hits inside `HudController.swift` (until Task 2) or zero after Task 2. Do not leave a compile broken mid-task longer than needed — if building after this step alone, Task 2 must land in the same working session before a green build is claimed.

- [ ] **Step 3: Commit**

```bash
git add mac/GraffitiMac/Sources/Config.swift
git commit -m "$(cat <<'EOF'
Raise Mac HUD size ceiling to the screen.

@changed **HUD max size** is now the visible screen minus a margin instead of a fixed 900x560 box
EOF
)"
```

Note: If Config and HudController must ship together to compile, fold Steps 1–3 of Task 1 into Task 2’s single commit instead (preferred). Prefer **one commit** covering Config + HudController if the project will not build with only Config changed.

---

### Task 2: HudController — independent measure + screen clamp

**Files:**
- Modify: `mac/GraffitiMac/Sources/HudController.swift`
- Modify: `mac/GraffitiMac/Sources/Config.swift` (if not committed in Task 1)

**Interfaces:**
- Consumes: `Config.hudScreenMargin`, `Config.hudMinSize`, `Config.hudPadding`, `Config.hudFooterHeight`
- Produces: unchanged `show(text:messageId:keepUntilClicked:isError:onFlag:)` public API; panel frame sized per spray

- [ ] **Step 1: Replace sizing block in `show(...)`**

In `HudController.show`, keep attributed-string setup and Flag footer logic. Replace the text view layout / size calculation (from text view creation through `contentHeight`) with:

```swift
let textView = NSTextView(frame: .zero)
textView.isEditable = false
textView.isSelectable = false
textView.drawsBackground = false
textView.backgroundColor = .clear
textView.textContainerInset = pad
textView.textStorage?.setAttributedString(attributed)
textView.textContainer?.lineFragmentPadding = 0
// Critical: do not track text view width while measuring natural size.
textView.textContainer?.widthTracksTextView = false
textView.textContainer?.heightTracksTextView = false
textView.isVerticallyResizable = true
textView.isHorizontallyResizable = true
textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)

guard let layoutManager = textView.layoutManager, let textContainer = textView.textContainer else {
    return
}

textContainer.containerSize = NSSize(
    width: CGFloat.greatestFiniteMagnitude,
    height: CGFloat.greatestFiniteMagnitude
)
layoutManager.ensureLayout(for: textContainer)
let natural = layoutManager.usedRect(for: textContainer).size

let screen = NSScreen.main ?? NSScreen.screens.first
let margin = Config.hudScreenMargin
let maxPanel = screen.map { frame -> NSSize in
    NSSize(
        width: max(Config.hudMinSize.width, frame.visibleFrame.width - margin * 2),
        height: max(Config.hudMinSize.height, frame.visibleFrame.height - margin * 2)
    )
} ?? NSSize(width: 1200, height: 800)

let maxTextHeight = max(Config.hudMinSize.height, maxPanel.height - footerHeight)

let contentWidth = min(
    max(ceil(natural.width) + pad.width * 2, Config.hudMinSize.width),
    maxPanel.width
)
textContainer.containerSize = NSSize(
    width: contentWidth - pad.width * 2,
    height: CGFloat.greatestFiniteMagnitude
)
layoutManager.ensureLayout(for: textContainer)
let used = layoutManager.usedRect(for: textContainer).size
let textHeight = min(
    max(ceil(used.height) + pad.height * 2, Config.hudMinSize.height),
    maxTextHeight
)
let contentHeight = textHeight + footerHeight
textView.frame = NSRect(x: 0, y: footerHeight, width: contentWidth, height: textHeight)
```

Keep the existing chrome / Flag / panel construction and centering that follows. Ensure `show` still begins with `dismiss(animated: false)` so each spray gets a new panel.

Do **not** add an `NSScrollView`.

- [ ] **Step 2: Build**

Open/build GraffitiMac in Xcode, or from the Mac project directory:

```bash
xcodebuild -project mac/GraffitiMac/GraffitiMac.xcodeproj -scheme GraffitiMac -configuration Debug build
```

Expected: **BUILD SUCCEEDED**.

- [ ] **Step 3: Manual smoke (acceptance)**

Run the app (Debug). Prefer **Keep HUD Until Clicked** on.

1. **Show spray** until you get a short/small spray — note panel size.
2. **Show spray** again until you get a wide multi-line ASCII piece (~80 columns / ~10 lines). Panel must grow; lines must not wrap; nothing chopped at the bottom.
3. Trigger a fetch error HUD (e.g. bad `GRAFFITI_URL`) — still at least min size; no Flag footer.
4. Confirm no scrollbars on the spray HUD.

- [ ] **Step 4: Commit**

```bash
git add mac/GraffitiMac/Sources/Config.swift mac/GraffitiMac/Sources/HudController.swift
git commit -m "$(cat <<'EOF'
Fix Mac HUD clipping on tall sprays and re-shows.

@fixed **spray HUD** sizes to each spray instead of sticking to a prior panel size
@fixed **tall or wide sprays** no longer clip against a fixed 900x560 max
@changed **HUD max size** follows the visible screen with a 32pt margin
EOF
)"
```

If Task 1 already committed Config alone, omit Config from `git add` and drop the `@changed` line if it would duplicate.

---

## Spec coverage (self-review)

| Spec requirement | Task |
|------------------|------|
| Dismiss before rebuild / no reused frame | Task 2 (existing `dismiss` at start of `show` + new panel each time) |
| Measure without `widthTracksTextView` | Task 2 |
| Size = text + padding + footer | Task 2 |
| Keep min size | Task 2 |
| Replace fixed max with screen − 32pt | Tasks 1–2 |
| Center unchanged | Task 2 (leave existing placement) |
| No scrollbars | Task 2 (explicit non-goal) |
| Oversize screen may still clip | Task 2 (`min(..., maxPanel)`) |
| Error HUD same path, no Flag | unchanged `showFlag` logic |

No placeholders. No XCTest target added (YAGNI given none exists).
