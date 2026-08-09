import AppKit
import ServiceManagement

@main
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private let hud = HudController()
    private let fetcher = SprayFetcher()
    private var wallWindow: WallWebWindowController?
    private var openAtLoginItem: NSMenuItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        setupStatusItem()
        refreshOpenAtLoginState()
        Task { await showSpray(quietOnFailure: true) }
    }

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = item.button {
            if let image = NSImage(named: "StatusBarIcon") {
                image.isTemplate = true
                button.image = image
            } else {
                button.title = "꒰"
            }
            button.toolTip = "graffiti.moe"
            button.setAccessibilityLabel("graffiti.moe")
        }
        item.menu = buildMenu()
        statusItem = item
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

        let login = NSMenuItem(
            title: "Open at Login",
            action: #selector(toggleOpenAtLogin(_:)),
            keyEquivalent: ""
        )
        login.target = self
        menu.addItem(login)
        openAtLoginItem = login

        menu.addItem(.separator())

        menu.addItem(withTitle: "Quit Graffiti", action: #selector(quit), keyEquivalent: "q")
            .target = self

        return menu
    }

    @objc private func showSprayMenu() {
        Task { await showSpray(quietOnFailure: false) }
    }

    private func showSpray(quietOnFailure: Bool) async {
        do {
            let text = try await fetcher.fetchRandom()
            await MainActor.run {
                hud.show(text: text)
            }
        } catch {
            if quietOnFailure { return }
            await MainActor.run {
                hud.showError("Couldn't fetch spray\n\(error.localizedDescription)")
            }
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

    @objc private func quit() {
        hud.dismiss(animated: false)
        NSApp.terminate(nil)
    }
}
