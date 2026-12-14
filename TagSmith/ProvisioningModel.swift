import Observation

@MainActor
@Observable
final class ProvisioningModel {
    enum Check: Equatable {
        case running
        case finished(URLCheckResult)
    }

    enum Step: Equatable {
        case scan(rejected: String?)
        case approve(TagURL)
        case verify(TagURL, Check)
        case write(TagURL, WriteProgress)
    }

    struct WriteProgress: Equatable {
        enum Phase: Equatable {
            case ready, running, failed(String), finished
        }

        var phase: Phase = .ready
        var done: Set<NFCStage> = []
    }

    private(set) var step: Step = .scan(rejected: nil)

    func scanned(_ text: String) {
        if let tagURL = TagURL(scanned: text) {
            step = .approve(tagURL)
        } else {
            step = .scan(rejected: text)
        }
    }

    func approve(_ tagURL: TagURL) async {
        await runCheck(tagURL)
    }

    func retryCheck(_ tagURL: TagURL) async {
        await runCheck(tagURL)
    }

    func continueToWrite(_ tagURL: TagURL) {
        step = .write(tagURL, WriteProgress())
    }

    func write(_ tagURL: TagURL, lock: Bool) async {
        step = .write(tagURL, WriteProgress(phase: .running))
        let writer = NFCTagWriter(url: tagURL.url, lock: lock) { [weak self] stage in
            Task { @MainActor in self?.mark(stage, for: tagURL) }
        }
        do {
            try await writer.run()
            update(tagURL) { $0.phase = .finished }
        } catch {
            update(tagURL) { $0.phase = .failed(error.localizedDescription) }
        }
    }

    func restart() {
        step = .scan(rejected: nil)
    }

    private func mark(_ stage: NFCStage, for tagURL: TagURL) {
        update(tagURL) { $0.done.insert(stage) }
    }

    private func update(_ tagURL: TagURL, _ change: (inout WriteProgress) -> Void) {
        guard case .write(let current, var progress) = step, current == tagURL else { return }
        change(&progress)
        step = .write(tagURL, progress)
    }

    private func runCheck(_ tagURL: TagURL) async {
        step = .verify(tagURL, .running)
        let result = await URLChecker.check(tagURL.url)
        // Ignore a late result if the operator rescanned in the meantime.
        guard case .verify(let current, _) = step, current == tagURL else { return }
        step = .verify(tagURL, .finished(result))
    }
}
