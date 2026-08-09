import Foundation

struct Spray {
    let id: Int?
    let body: String
}

enum SprayFetcherError: LocalizedError {
    case badStatus(Int)
    case emptyBody
    case missingCsrf
    case transport(Error)

    var errorDescription: String? {
        switch self {
        case .badStatus(let code):
            return "Server returned HTTP \(code)"
        case .emptyBody:
            return "Empty spray from server"
        case .missingCsrf:
            return "Could not get CSRF token"
        case .transport(let error):
            return error.localizedDescription
        }
    }
}

struct SprayFetcher {
    var session: URLSession = {
        let config = URLSessionConfiguration.default
        config.httpCookieAcceptPolicy = .always
        config.httpShouldSetCookies = true
        return URLSession(configuration: config)
    }()

    func fetchRandom() async throws -> Spray {
        var request = URLRequest(url: Config.randomURL)
        request.timeoutInterval = 12
        request.setValue("GraffitiMac/1.0", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await session.data(for: request)
            let http = response as? HTTPURLResponse
            let status = http?.statusCode ?? 0
            guard (200..<300).contains(status) else {
                throw SprayFetcherError.badStatus(status)
            }
            guard let text = String(data: data, encoding: .utf8)?
                .trimmingCharacters(in: CharacterSet(charactersIn: "\n"))
                .trimmingCharacters(in: .whitespacesAndNewlines),
                  !text.isEmpty
            else {
                throw SprayFetcherError.emptyBody
            }
            let idHeader = http?.value(forHTTPHeaderField: "X-Graffiti-Id")?
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let id = idHeader.flatMap(Int.init)
            return Spray(id: id, body: text)
        } catch let error as SprayFetcherError {
            throw error
        } catch {
            throw SprayFetcherError.transport(error)
        }
    }

    /// Toggle community flag. Returns true when the spray is flagged after the call.
    func flag(messageId: Int) async throws -> Bool {
        let csrf = try await fetchCsrf()
        var request = URLRequest(url: Config.flagURL)
        request.httpMethod = "POST"
        request.timeoutInterval = 12
        request.setValue("GraffitiMac/1.0", forHTTPHeaderField: "User-Agent")
        request.setValue("application/x-www-form-urlencoded; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.setValue("text/plain", forHTTPHeaderField: "Accept")

        var parts = URLComponents()
        parts.queryItems = [
            URLQueryItem(name: "csrf_token", value: csrf),
            URLQueryItem(name: "id", value: String(messageId)),
        ]
        request.httpBody = Data((parts.percentEncodedQuery ?? "").utf8)

        do {
            let (data, response) = try await session.data(for: request)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            guard (200..<300).contains(status) else {
                throw SprayFetcherError.badStatus(status)
            }
            let text = String(data: data, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return text == "Flagged."
        } catch let error as SprayFetcherError {
            throw error
        } catch {
            throw SprayFetcherError.transport(error)
        }
    }

    private func fetchCsrf() async throws -> String {
        var request = URLRequest(url: Config.csrfURL)
        request.timeoutInterval = 12
        request.setValue("GraffitiMac/1.0", forHTTPHeaderField: "User-Agent")
        request.setValue("text/plain", forHTTPHeaderField: "Accept")

        do {
            let (data, response) = try await session.data(for: request)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            guard (200..<300).contains(status) else {
                throw SprayFetcherError.badStatus(status)
            }
            let token = String(data: data, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !token.isEmpty else {
                throw SprayFetcherError.missingCsrf
            }
            return token
        } catch let error as SprayFetcherError {
            throw error
        } catch {
            throw SprayFetcherError.transport(error)
        }
    }
}
