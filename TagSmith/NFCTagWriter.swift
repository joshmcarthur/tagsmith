import CoreNFC

enum NFCStage: CaseIterable {
    case checked, written, readBack, locked
}

struct NFCWriteError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

/// One NFC session, one tap: check the tag, write the URL, read it back, optionally lock the tag.
final class NFCTagWriter: NSObject, NFCNDEFReaderSessionDelegate {
    static var isAvailable: Bool { NFCNDEFReaderSession.readingAvailable }

    private let url: URL
    private let lock: Bool
    private let onProgress: (NFCStage) -> Void
    private var continuation: CheckedContinuation<Void, Error>?
    private var outcome: Result<Void, Error>?
    private var handlingTag = false

    init(url: URL, lock: Bool, onProgress: @escaping (NFCStage) -> Void) {
        self.url = url
        self.lock = lock
        self.onProgress = onProgress
    }

    func run() async throws {
        try await withCheckedThrowingContinuation { continuation in
            self.continuation = continuation
            let session = NFCNDEFReaderSession(delegate: self, queue: nil, invalidateAfterFirstRead: false)
            session.alertMessage = "Hold the top of your iPhone near the tag."
            session.begin()
        }
    }

    // MARK: Payload helpers (no hardware needed)

    static func message(for url: URL) -> NFCNDEFMessage? {
        NFCNDEFPayload.wellKnownTypeURIPayload(url: url).map { NFCNDEFMessage(records: [$0]) }
    }

    /// True when the message holds exactly one URI record for `url`.
    static func matches(_ message: NFCNDEFMessage?, _ url: URL) -> Bool {
        guard let message, message.records.count == 1,
              let found = message.records[0].wellKnownTypeURIPayload()
        else { return false }
        return found.absoluteString == url.absoluteString
    }

    // MARK: Session

    private func process(_ tag: NFCNDEFTag, in session: NFCNDEFReaderSession) async throws {
        try await session.connect(to: tag)
        let (status, capacity) = try await tag.queryNDEFStatus()
        switch status {
        case .notSupported: throw NFCWriteError(message: "This tag does not support NDEF.")
        case .readOnly: throw NFCWriteError(message: "This tag is already locked.")
        case .readWrite: break
        @unknown default: throw NFCWriteError(message: "Unknown tag status.")
        }
        guard let message = Self.message(for: url) else {
            throw NFCWriteError(message: "Could not encode the URL.")
        }
        guard message.length <= capacity else {
            throw NFCWriteError(message: "The URL needs \(message.length) bytes. The tag holds \(capacity).")
        }
        onProgress(.checked)

        // Skip the write when the tag already holds the URL: this is the retry path after a failed lock.
        let existing = try? await tag.readNDEF()
        if !Self.matches(existing, url) {
            try await tag.writeNDEF(message)
        }
        onProgress(.written)

        let readBack = try? await tag.readNDEF()
        guard Self.matches(readBack, url) else {
            throw NFCWriteError(message: "The tag did not read back the URL. Try again.")
        }
        onProgress(.readBack)

        guard lock else { return }
        try await tag.writeLock()
        let (after, _) = try await tag.queryNDEFStatus()
        guard after == .readOnly else {
            throw NFCWriteError(message: "The lock did not take effect. Tap the tag again.")
        }
        onProgress(.locked)
    }

    private func finish(_ result: Result<Void, Error>) {
        guard let continuation else { return }
        self.continuation = nil
        continuation.resume(with: result)
    }

    // MARK: NFCNDEFReaderSessionDelegate

    func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs messages: [NFCNDEFMessage]) {}

    func readerSession(_ session: NFCNDEFReaderSession, didDetect tags: [NFCNDEFTag]) {
        guard !handlingTag else { return }
        guard tags.count == 1, let tag = tags.first else {
            session.alertMessage = "More than one tag found. Remove the extra tags."
            DispatchQueue.global().asyncAfter(deadline: .now() + 1) { session.restartPolling() }
            return
        }
        handlingTag = true
        Task {
            do {
                try await process(tag, in: session)
                outcome = .success(())
                session.alertMessage = lock ? "Written, verified and locked." : "Written and verified."
                session.invalidate()
            } catch {
                outcome = .failure(error)
                session.invalidate(errorMessage: error.localizedDescription)
            }
        }
    }

    func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: Error) {
        if let outcome {
            finish(outcome)
        } else if (error as? NFCReaderError)?.code == .readerSessionInvalidationErrorUserCanceled {
            finish(.failure(NFCWriteError(message: "Cancelled.")))
        } else {
            finish(.failure(error))
        }
    }
}
