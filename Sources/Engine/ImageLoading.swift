import EngineVM
import Foundation

private final class ImageLoadCancellation: @unchecked Sendable {
    private let lock = NSLock()
    private var cancellation: (any NetworkCancellable)?
    private var isCancelled = false

    func hold(_ made: any NetworkCancellable) {
        let cancelNow = lock.withLock {
            cancellation = made
            return isCancelled
        }
        if cancelNow { made.cancel() }
    }

    func cancel() {
        let held = lock.withLock {
            isCancelled = true
            return cancellation
        }
        held?.cancel()
    }
}

extension ProgramSession {
    @MainActor
    public func loadImage(_ text: String) async -> LoadedImage? {
        guard !isSessionClosed, !text.isEmpty else { return nil }
        let record = NetworkRequestRecord(id: -1, url: text, method: "GET", headers: [], body: nil)
        if let refusal = admitImageRequest(record) {
            networkRefused?(refusal)
            return nil
        }
        guard let request = networkRequest(from: record), let transport = imageTransport() else { return nil }
        await waitForImageSlot()
        defer { finishImageSlot() }
        guard !Task.isCancelled, !isSessionClosed else { return nil }
        let policy = networkAccess.policy
        let redirects = RedirectLog()
        let cancellation = ImageLoadCancellation()
        let loaded: LoadedImage? = await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                let sent = transport.send(request, limits: policy.limits, allowsRedirect: { url in
                    let allowed = policy.refusal(for: url.absoluteString) == nil
                    if !allowed { redirects.record(url) }
                    return allowed
                }) { response in
                    guard case .success(let status, let body, _) = response, (200..<300).contains(status) else {
                        continuation.resume(returning: nil)
                        return
                    }
                    continuation.resume(returning: decodedProgramImage(body))
                }
                cancellation.hold(sent)
            }
        } onCancel: {
            cancellation.cancel()
        }
        for url in redirects.urls {
            recordRefusal(url.absoluteString, .redirectNotAllowed(url.absoluteString))
        }
        return isSessionClosed ? nil : loaded
    }
}
