import AppKit
import WebKit

@MainActor
final class WallWebWindowController: NSWindowController, NSWindowDelegate {
    private let webView: WKWebView

    init(url: URL) {
        let config = WKWebViewConfiguration()
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        let webView = WKWebView(frame: NSRect(x: 0, y: 0, width: 820, height: 640), configuration: config)
        webView.allowsBackForwardNavigationGestures = true
        self.webView = webView

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 820, height: 640),
            styleMask: [.titled, .closable, .resizable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Spray - graffiti.moe"
        window.minSize = NSSize(width: 480, height: 360)
        window.contentView = webView
        window.center()
        window.isReleasedWhenClosed = false

        super.init(window: window)
        window.delegate = self
        webView.load(URLRequest(url: url))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func show() {
        // Become a normal app while the spray window is up so Edit/Window menus
        // (and ⌘V / ⌘W) are available in the menu bar.
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
    }
}
