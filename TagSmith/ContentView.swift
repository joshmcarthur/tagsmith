import SwiftUI

struct ContentView: View {
    @State private var model = ProvisioningModel()

    var body: some View {
        VStack(spacing: 20) {
            switch model.step {
            case .scan(let rejected):
                ScanStep(rejected: rejected, onScan: model.scanned)
            case .approve(let tagURL):
                ApproveStep(tagURL: tagURL,
                            onApprove: { Task { await model.approve(tagURL) } },
                            onRescan: model.restart)
            case .verify(let tagURL, let check):
                VerifyStep(tagURL: tagURL, check: check,
                           onRetry: { Task { await model.retryCheck(tagURL) } },
                           onContinue: { model.continueToWrite(tagURL) },
                           onRescan: model.restart)
            case .write(let tagURL):
                WriteStepPlaceholder(tagURL: tagURL, onRescan: model.restart)
            }
        }
        .padding()
    }
}

private struct ScanStep: View {
    let rejected: String?
    let onScan: (String) -> Void

    var body: some View {
        Text("Scan the QR code").font(.title2.bold())
        if let rejected {
            Text("That QR code is not an http(s) URL: \(rejected)")
                .font(.callout).foregroundStyle(.red)
        }
        if QRScannerView.isReady {
            QRScannerView(onScan: onScan)
                .clipShape(RoundedRectangle(cornerRadius: 16))
        } else {
            ContentUnavailableView("Camera unavailable", systemImage: "camera.fill",
                description: Text("Allow camera access in Settings. QR scanning needs an A12 chip or newer."))
        }
    }
}

private struct ApproveStep: View {
    let tagURL: TagURL
    let onApprove: () -> Void
    let onRescan: () -> Void

    var body: some View {
        Text("Approve this URL").font(.title2.bold())
        Text(tagURL.string)
            .font(.system(.title3, design: .monospaced))
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
        ForEach(tagURL.warnings, id: \.self) { warning in
            Label(warning, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
        }
        Spacer()
        Button("Approve and check URL", action: onApprove).buttonStyle(.borderedProminent)
        Button("Rescan", role: .cancel, action: onRescan)
    }
}

private struct VerifyStep: View {
    let tagURL: TagURL
    let check: ProvisioningModel.Check
    let onRetry: () -> Void
    let onContinue: () -> Void
    let onRescan: () -> Void

    var body: some View {
        Text("Check the URL").font(.title2.bold())
        Text(tagURL.string).font(.system(.callout, design: .monospaced))
        switch check {
        case .running:
            ProgressView("Requesting the URL…")
            Spacer()
        case .finished(let result):
            Label(summary(result), systemImage: result.passed ? "checkmark.circle.fill" : "xmark.octagon.fill")
                .foregroundStyle(result.passed ? .green : .red)
            if let finalURL = result.finalURL, finalURL != tagURL.url {
                Text("Redirected to \(finalURL.absoluteString)").font(.footnote)
            }
            Spacer()
            Button(result.passed ? "Continue to tag" : "Continue anyway", action: onContinue)
                .buttonStyle(.borderedProminent)
            if !result.passed { Button("Retry", action: onRetry) }
            Button("Rescan", role: .cancel, action: onRescan)
        }
    }

    private func summary(_ result: URLCheckResult) -> String {
        if let status = result.statusCode { return "HTTP \(status)" }
        return result.errorDescription ?? "No response"
    }
}

private struct WriteStepPlaceholder: View {
    let tagURL: TagURL
    let onRescan: () -> Void

    var body: some View {
        Text("Ready to write").font(.title2.bold())
        Text(tagURL.string).font(.system(.callout, design: .monospaced))
        Text("NFC writing is not built yet.").foregroundStyle(.secondary)
        Spacer()
        Button("Start over", action: onRescan)
    }
}
