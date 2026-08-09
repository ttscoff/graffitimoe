import AppKit

@main
@MainActor
enum GraffitiMacMain {
    static func main() {
        NSLog("GraffitiMac: main() starting")
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }
}
