import AppKit
import Foundation

enum Config {
    static let defaultBaseURL = "https://graffiti.moe"
    static let prefsBaseURLKey = "GRAFFITI_URL"
    static let keepHudUntilClickedKey = "keepHudUntilClicked"

    static let hudDisplaySeconds: TimeInterval = 5
    static let hudFontSize: CGFloat = 17
    static let hudPadding = NSSize(width: 28, height: 24)
    static let hudFooterHeight: CGFloat = 40
    static let hudMinSize = NSSize(width: 360, height: 96)
    static let hudMaxSize = NSSize(width: 900, height: 560)
    static let hudBackground = NSColor(calibratedWhite: 0.07, alpha: 0.96)
    static let hudCornerRadius: CGFloat = 14

    static var keepHudUntilClicked: Bool {
        get { UserDefaults.standard.bool(forKey: keepHudUntilClickedKey) }
        set { UserDefaults.standard.set(newValue, forKey: keepHudUntilClickedKey) }
    }

    static var baseURL: URL {
        let env = ProcessInfo.processInfo.environment["GRAFFITI_URL"]?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let stored = UserDefaults.standard.string(forKey: prefsBaseURLKey)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let raw = [env, stored].compactMap { $0 }.first { !$0.isEmpty } ?? defaultBaseURL
        return URL(string: raw.hasSuffix("/") ? String(raw.dropLast()) : raw)
            ?? URL(string: defaultBaseURL)!
    }

    static var randomURL: URL {
        var components = URLComponents(url: baseURL.appendingPathComponent("random"), resolvingAgainstBaseURL: false)!
        components.queryItems = [URLQueryItem(name: "color", value: "always")]
        return components.url!
    }

    static var addURL: URL {
        baseURL.appendingPathComponent("add")
    }

    static var homeURL: URL {
        baseURL
    }

    static var csrfURL: URL {
        baseURL.appendingPathComponent("csrf")
    }

    static var flagURL: URL {
        baseURL.appendingPathComponent("flag")
    }
}
