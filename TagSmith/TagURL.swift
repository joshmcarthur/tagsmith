import Foundation

/// A scanned URL that is safe to offer for approval, plus anything the operator should look at twice.
struct TagURL: Equatable {
    let string: String
    let url: URL
    let warnings: [String]

    /// Returns nil unless `scanned` is an http(s) URL with a host.
    init?(scanned: String) {
        let text = scanned.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let components = URLComponents(string: text),
              let scheme = components.scheme,
              ["http", "https"].contains(scheme.lowercased()),
              let host = components.host, !host.isEmpty,
              let url = components.url
        else { return nil }

        var warnings: [String] = []
        if scheme.lowercased() != "https" {
            warnings.append("The scheme is not https.")
        }
        if scheme != scheme.lowercased() {
            warnings.append("The scheme is not lowercase. Android cameras may show this QR code as plain text.")
        }
        if host != host.lowercased() {
            warnings.append("The host is not lowercase.")
        }
        self.string = text
        self.url = url
        self.warnings = warnings
    }
}
