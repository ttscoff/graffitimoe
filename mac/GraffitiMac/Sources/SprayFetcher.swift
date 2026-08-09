import Foundation

enum SprayFetcherError: LocalizedError {
    case badStatus(Int)
    case emptyBody
    case transport(Error)

    var errorDescription: String? {
        switch self {
        case .badStatus(let code):
            return "Server returned HTTP \(code)"
        case .emptyBody:
            return "Empty spray from server"
        case .transport(let error):
            return error.localizedDescription
        }
    }
}

struct SprayFetcher {
    var session: URLSession = .shared

    func fetchRandom() async throws -> String {
        var request = URLRequest(url: Config.randomURL)
        request.timeoutInterval = 12
        request.setValue("GraffitiMac/1.0", forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await session.data(for: request)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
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
            return text
        } catch let error as SprayFetcherError {
            throw error
        } catch {
            throw SprayFetcherError.transport(error)
        }
    }
}
