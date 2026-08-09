import AppKit
import ServiceManagement
import Sparkle

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private let hud = HudController()
    private let fetcher = SprayFetcher()
    private var wallWindow: WallWebWindowController?
    private var openAtLoginItem: NSMenuItem?
    private var keepHudItem: NSMenuItem?
    private lazy var updaterController = SPUStandardUpdaterController(
        startingUpdater: true,
        updaterDelegate: nil,
        userDriverDelegate: nil
    )

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        AppMainMenu.install()
        setupStatusItem()
        refreshOpenAtLoginState()
        refreshKeepHudState()
        NSLog("GraffitiMac: launched baseURL=%@", Config.baseURL.absoluteString)

        // Debug runs should surface fetch failures; release stays quiet on login.
        #if DEBUG
        let quiet = false
        #else
        let quiet = true
        #endif
        Task { await showSpray(quietOnFailure: quiet) }
    }

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        guard let button = item.button else {
            NSLog("GraffitiMac: status item button was nil")
            return
        }

        if let image = NSImage(named: "StatusBarIcon") {
            image.isTemplate = true
            button.image = image
            button.imagePosition = .imageOnly
        } else if let symbol = NSImage(systemSymbolName: "paintbrush.pointed.fill", accessibilityDescription: "graffiti.moe") {
            symbol.isTemplate = true
            button.image = symbol
        }
        button.title = ""
        button.toolTip = "graffiti.moe"
        button.setAccessibilityLabel("graffiti.moe")

        item.menu = buildMenu()
        statusItem = item
        NSLog("GraffitiMac: status item installed")
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()

        menu.addItem(withTitle: "Show spray", action: #selector(showSprayMenu), keyEquivalent: "r")
            .target = self

        menu.addItem(withTitle: "Spray…", action: #selector(openWall), keyEquivalent: "s")
            .target = self

        menu.addItem(withTitle: "Open graffiti.moe", action: #selector(openHome), keyEquivalent: "o")
            .target = self

        menu.addItem(.separator())

        let keepHud = NSMenuItem(
            title: "Keep HUD Until Clicked",
            action: #selector(toggleKeepHud(_:)),
            keyEquivalent: ""
        )
        keepHud.target = self
        menu.addItem(keepHud)
        keepHudItem = keepHud

        let login = NSMenuItem(
            title: "Open at Login",
            action: #selector(toggleOpenAtLogin(_:)),
            keyEquivalent: ""
        )
        login.target = self
        menu.addItem(login)
        openAtLoginItem = login

        menu.addItem(.separator())

        let updates = NSMenuItem(
            title: "Check for Updates…",
            action: #selector(checkForUpdates(_:)),
            keyEquivalent: ""
        )
        updates.target = self
        menu.addItem(updates)

        menu.addItem(.separator())

        menu.addItem(withTitle: "Quit Graffiti", action: #selector(quit), keyEquivalent: "q")
            .target = self

        return menu
    }

    @objc private func showSprayMenu() {
        Task { await showSpray(quietOnFailure: false) }
    }

    private func showSpray(quietOnFailure: Bool) async {
        let refresh: () -> Void = { [weak self] in
            Task { await self?.showSpray(quietOnFailure: false) }
        }
        do {
            let spray = try await fetcher.fetchRandom()
            NSLog("GraffitiMac: fetched spray id=%@ (%ld chars)", spray.id.map(String.init) ?? "?", spray.body.count)
            hud.show(
                text: spray.body,
                messageId: spray.id,
                keepUntilClicked: Config.keepHudUntilClicked,
                onFlag: { [weak self] id in
                    Task { await self?.flagSpray(id: id) }
                },
                onRefresh: refresh
            )
        } catch {
            NSLog("GraffitiMac: fetch failed: %@", error.localizedDescription)
            if quietOnFailure { return }
            hud.showError(
                "Couldn't fetch spray\n\(error.localizedDescription)",
                keepUntilClicked: Config.keepHudUntilClicked,
                onRefresh: refresh
            )
        }
    }

    private func flagSpray(id: Int) async {
        do {
            let flagged = try await fetcher.flag(messageId: id)
            NSLog("GraffitiMac: flag id=%ld -> %@", id, flagged ? "Flagged" : "Unflagged")
            hud.setFlagged(flagged)
        } catch {
            NSLog("GraffitiMac: flag failed: %@", error.localizedDescription)
            hud.setFlagged(false)
            hud.setFlagBusy(false)
        }
    }

    @objc private func openWall() {
        if let existing = wallWindow {
            existing.show()
            return
        }
        let controller = WallWebWindowController(url: Config.addURL)
        wallWindow = controller
        controller.show()
    }

    @objc private func openHome() {
        NSWorkspace.shared.open(Config.homeURL)
    }

    @objc private func toggleKeepHud(_ sender: NSMenuItem) {
        Config.keepHudUntilClicked.toggle()
        refreshKeepHudState()
    }

    private func refreshKeepHudState() {
        keepHudItem?.state = Config.keepHudUntilClicked ? .on : .off
    }

    @objc private func toggleOpenAtLogin(_ sender: NSMenuItem) {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled {
                try service.unregister()
            } else {
                try service.register()
            }
        } catch {
            hud.showError("Login Items\n\(error.localizedDescription)")
        }
        refreshOpenAtLoginState()
    }

    private func refreshOpenAtLoginState() {
        let enabled = SMAppService.mainApp.status == .enabled
        openAtLoginItem?.state = enabled ? .on : .off
    }

    @objc private func checkForUpdates(_ sender: Any?) {
        updaterController.checkForUpdates(sender)
    }

    @objc private func quit() {
        hud.dismiss(animated: false)
        NSApp.terminate(nil)
    }
}
