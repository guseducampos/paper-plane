import EngineVM
import Foundation

private final class ImageLoadCancellation: @unchecked Sendable {
    private let lock = NSLock()
    private var cancellation: (any NetworkCancellable)?
    private var isCancelled = false
    private var continuation: CheckedContinuation<LoadedImage?, Never>?

    func answer(with waiting: CheckedContinuation<LoadedImage?, Never>) {
        let cancelledAlready = lock.withLock {
            continuation = waiting
            return isCancelled
        }
        if cancelledAlready { resume(returning: nil) }
    }

    func resume(returning image: LoadedImage?) {
        let waiting = lock.withLock {
            defer { continuation = nil }
            return continuation
        }
        waiting?.resume(returning: image)
    }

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
        resume(returning: nil)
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
        guard await waitForImageSlot() else { return nil }
        defer { finishImageSlot() }
        guard !Task.isCancelled, !isSessionClosed else { return nil }
        let policy = networkAccess.policy
        let budget = decodedImageBudget
        let redirects = RedirectLog()
        let cancellation = ImageLoadCancellation()
        let loaded: LoadedImage? = await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                cancellation.answer(with: continuation)
                let sent = transport.send(request, limits: policy.limits, allowsRedirect: { url in
                    let allowed = policy.refusal(for: url.absoluteString) == nil
                    if !allowed { redirects.record(url) }
                    return allowed
                }) { response in
                    guard case .success(let status, let body, _) = response, (200..<300).contains(status) else {
                        cancellation.resume(returning: nil)
                        return
                    }
                    cancellation.resume(returning: decodedProgramImage(body, budget: budget))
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
