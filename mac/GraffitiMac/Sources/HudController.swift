import AppKit

@MainActor
final class HudController {
    private var panel: NSPanel?
    private var dismissWorkItem: DispatchWorkItem?
    private var localMonitor: Any?
    private let displaySeconds: TimeInterval

    init(displaySeconds: TimeInterval = Config.hudDisplaySeconds) {
        self.displaySeconds = displaySeconds
    }

    func show(text: String, isError: Bool = false) {
        dismiss(animated: false)

        let font = NSFont.monospacedSystemFont(ofSize: Config.hudFontSize, weight: isError ? .medium : .regular)
        let attributed = isError
            ? NSAttributedString(string: text, attributes: [
                .font: font,
                .foregroundColor: NSColor(calibratedRed: 1, green: 0.55, blue: 0.55, alpha: 1),
            ])
            : AnsiParser.attributedString(from: text, font: font)

        let pad = Config.hudPadding
        let textView = NSTextView(frame: .zero)
        textView.isEditable = false
        textView.isSelectable = false
        textView.drawsBackground = false
        textView.backgroundColor = .clear
        textView.textContainerInset = pad
        textView.textStorage?.setAttributedString(attributed)
        textView.textContainer?.lineFragmentPadding = 0
        textView.textContainer?.widthTracksTextView = true
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)

        guard let layoutManager = textView.layoutManager, let textContainer = textView.textContainer else {
            return
        }
        // Measure unconstrained width first for short sprays, then clamp.
        textContainer.containerSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        layoutManager.ensureLayout(for: textContainer)
        let natural = layoutManager.usedRect(for: textContainer).size
        let contentWidth = min(max(natural.width + pad.width * 2, Config.hudMinSize.width), Config.hudMaxSize.width)
        textContainer.containerSize = NSSize(width: contentWidth - pad.width * 2, height: CGFloat.greatestFiniteMagnitude)
        layoutManager.ensureLayout(for: textContainer)
        let used = layoutManager.usedRect(for: textContainer).size
        let contentHeight = min(max(used.height + pad.height * 2, Config.hudMinSize.height), Config.hudMaxSize.height)
        textView.frame = NSRect(x: 0, y: 0, width: contentWidth, height: contentHeight)

        let chrome = NSView(frame: NSRect(x: 0, y: 0, width: contentWidth, height: contentHeight))
        chrome.wantsLayer = true
        chrome.layer?.backgroundColor = Config.hudBackground.cgColor
        chrome.layer?.cornerRadius = Config.hudCornerRadius
        chrome.layer?.masksToBounds = true
        chrome.addSubview(textView)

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

        let screen = NSScreen.main ?? NSScreen.screens.first
        if let screen {
            let visible = screen.visibleFrame
            let x = visible.midX - contentWidth / 2
            let y = visible.midY - contentHeight / 2 + visible.height * 0.12
            panel.setFrame(NSRect(x: x, y: y, width: contentWidth, height: contentHeight), display: true)
        }

        let click = NSClickGestureRecognizer(target: self, action: #selector(handleClick))
        chrome.addGestureRecognizer(click)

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
        scheduleAutoDismiss()
    }

    func showError(_ message: String) {
        show(text: message, isError: true)
    }

    func dismiss(animated: Bool = true) {
        dismissWorkItem?.cancel()
        dismissWorkItem = nil
        if let monitor = localMonitor {
            NSEvent.removeMonitor(monitor)
            localMonitor = nil
        }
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
}
