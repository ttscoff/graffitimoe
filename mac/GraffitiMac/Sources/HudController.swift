import AppKit

@MainActor
final class HudController {
    private var panel: NSPanel?
    private var dismissWorkItem: DispatchWorkItem?
    private var localMonitor: Any?
    private var flagButton: NSButton?
    private var onFlag: ((Int) -> Void)?
    private var onRefresh: (() -> Void)?
    private var messageId: Int?
    private let displaySeconds: TimeInterval

    init(displaySeconds: TimeInterval = Config.hudDisplaySeconds) {
        self.displaySeconds = displaySeconds
    }

    func show(
        text: String,
        messageId: Int? = nil,
        keepUntilClicked: Bool = false,
        isError: Bool = false,
        onFlag: ((Int) -> Void)? = nil,
        onRefresh: (() -> Void)? = nil
    ) {
        dismiss(animated: false)
        self.messageId = messageId
        self.onFlag = onFlag
        self.onRefresh = onRefresh

        let font = NSFont.monospacedSystemFont(ofSize: Config.hudFontSize, weight: isError ? .medium : .regular)
        let attributed = isError
            ? NSAttributedString(string: text, attributes: [
                .font: font,
                .foregroundColor: NSColor(calibratedRed: 1, green: 0.55, blue: 0.55, alpha: 1),
            ])
            : AnsiParser.attributedString(from: text, font: font)

        let pad = Config.hudPadding
        let showFlag = !isError && messageId != nil
        let footerHeight: CGFloat = showFlag ? Config.hudFooterHeight : 0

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
        textView.isHorizontallyResizable = false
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

        let chrome = NSView(frame: NSRect(x: 0, y: 0, width: contentWidth, height: contentHeight))
        chrome.wantsLayer = true
        chrome.layer?.backgroundColor = Config.hudBackground.cgColor
        chrome.layer?.cornerRadius = Config.hudCornerRadius
        chrome.layer?.masksToBounds = true
        chrome.addSubview(textView)

        if showFlag, let messageId {
            let button = NSButton(frame: NSRect(
                x: contentWidth - pad.width - 72,
                y: 10,
                width: 72,
                height: 24
            ))
            button.title = "Flag"
            button.bezelStyle = .inline
            button.isBordered = false
            button.contentTintColor = NSColor(calibratedWhite: 0.72, alpha: 1)
            button.font = NSFont.systemFont(ofSize: 12, weight: .medium)
            button.target = self
            button.action = #selector(handleFlag)
            button.toolTip = "Report offensive or low-effort spray"
            button.setAccessibilityLabel("Flag spray")
            chrome.addSubview(button)
            flagButton = button

            let label = NSTextField(labelWithString: "#\(messageId)")
            label.font = NSFont.monospacedSystemFont(ofSize: 11, weight: .regular)
            label.textColor = NSColor(calibratedWhite: 0.45, alpha: 1)
            label.frame = NSRect(x: pad.width, y: 12, width: 120, height: 18)
            chrome.addSubview(label)
        } else {
            flagButton = nil
        }

        if onRefresh != nil {
            let refreshSize: CGFloat = 22
            let cornerInset: CGFloat = 4
            let refresh = NSButton(frame: NSRect(
                x: contentWidth - cornerInset - refreshSize,
                y: contentHeight - cornerInset - refreshSize,
                width: refreshSize,
                height: refreshSize
            ))
            let symbol = NSImage(
                systemSymbolName: "arrow.trianglehead.2.clockwise.rotate.90",
                accessibilityDescription: "Show another spray"
            ) ?? NSImage(
                systemSymbolName: "arrow.clockwise",
                accessibilityDescription: "Show another spray"
            )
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
        }

        let panel = NSPanel(
            contentRect: chrome.frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.isMovableByWindowBackground = true
        panel.hidesOnDeactivate = false
        panel.worksWhenModal = true
        panel.contentView = chrome
        panel.animationBehavior = .utilityWindow

        if let screen {
            let visible = screen.visibleFrame
            let x = min(max(visible.minX + margin, visible.midX - contentWidth / 2),
                        visible.maxX - margin - contentWidth)
            let rawY = visible.midY - contentHeight / 2 + visible.height * 0.12
            let y = min(max(visible.minY + margin, rawY),
                        visible.maxY - margin - contentHeight)
            panel.setFrame(NSRect(x: x, y: y, width: contentWidth, height: contentHeight), display: true)
        }

        // Click-to-dismiss on the spray text only so Flag and refresh stay clickable.
        let click = NSClickGestureRecognizer(target: self, action: #selector(handleClick))
        textView.addGestureRecognizer(click)

        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.keyCode == 53 { // Escape
                self?.dismiss(animated: true)
                return nil
            }
            return event
        }

        panel.alphaValue = 0
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.18
            panel.animator().alphaValue = 1
        }

        self.panel = panel
        if !keepUntilClicked {
            scheduleAutoDismiss()
        }
    }

    func showError(_ message: String, keepUntilClicked: Bool = false, onRefresh: (() -> Void)? = nil) {
        show(text: message, keepUntilClicked: keepUntilClicked, isError: true, onRefresh: onRefresh)
    }

    func setFlagged(_ flagged: Bool) {
        flagButton?.title = flagged ? "Flagged" : "Flag"
        flagButton?.contentTintColor = flagged
            ? NSColor(calibratedRed: 0.95, green: 0.45, blue: 0.45, alpha: 1)
            : NSColor(calibratedWhite: 0.72, alpha: 1)
        flagButton?.toolTip = flagged ? "Remove your flag" : "Report offensive or low-effort spray"
        flagButton?.isEnabled = true
    }

    func setFlagBusy(_ busy: Bool) {
        flagButton?.isEnabled = !busy
        if busy {
            flagButton?.title = "…"
        }
    }

    func dismiss(animated: Bool = true) {
        dismissWorkItem?.cancel()
        dismissWorkItem = nil
        if let monitor = localMonitor {
            NSEvent.removeMonitor(monitor)
            localMonitor = nil
        }
        flagButton = nil
        onFlag = nil
        onRefresh = nil
        messageId = nil
        guard let panel else { return }
        self.panel = nil
        if animated {
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 0.15
                panel.animator().alphaValue = 0
            }, completionHandler: {
                panel.orderOut(nil)
            })
        } else {
            panel.orderOut(nil)
        }
    }

    private func scheduleAutoDismiss() {
        dismissWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.dismiss(animated: true)
        }
        dismissWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + displaySeconds, execute: work)
    }

    @objc private func handleClick() {
        dismiss(animated: true)
    }

    @objc private func handleFlag() {
        guard let messageId else { return }
        setFlagBusy(true)
        onFlag?(messageId)
    }

    @objc private func handleRefresh() {
        onRefresh?()
    }
}
