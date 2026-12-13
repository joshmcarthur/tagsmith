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
        case write(TagURL)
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
        step = .write(tagURL)
    }

    func restart() {
        step = .scan(rejected: nil)
    }

    private func runCheck(_ tagURL: TagURL) async {
        step = .verify(tagURL, .running)
        let result = await URLChecker.check(tagURL.url)
        // Ignore a late result if the operator rescanned in the meantime.
        guard case .verify(let current, _) = step, current == tagURL else { return }
        step = .verify(tagURL, .finished(result))
    }
}
