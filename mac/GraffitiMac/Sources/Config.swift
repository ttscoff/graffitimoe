import Foundation

enum Config {
    static let defaultBaseURL = "https://graffiti.moe"
    static let prefsBaseURLKey = "GRAFFITI_URL"
    static let hudDisplaySeconds: TimeInterval = 4.5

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
}
