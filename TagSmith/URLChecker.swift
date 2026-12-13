import Foundation

struct URLCheckResult: Equatable {
    let statusCode: Int?
    let finalURL: URL?
    let errorDescription: String?

    var passed: Bool {
        guard let statusCode else { return false }
        return (200..<300).contains(statusCode)
    }
}

enum URLChecker {
    /// Requests `url` with GET, following redirects. Never throws: a failure is a result.
    static func check(_ url: URL, session: URLSession = .shared) async -> URLCheckResult {
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        do {
            let (_, response) = try await session.data(for: request)
            let http = response as? HTTPURLResponse
            return URLCheckResult(statusCode: http?.statusCode, finalURL: http?.url, errorDescription: nil)
        } catch {
            return URLCheckResult(statusCode: nil, finalURL: nil, errorDescription: error.localizedDescription)
        }
    }
}
