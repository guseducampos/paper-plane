import Foundation

final class ImageSlotWaiter: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<Bool, Never>?
    private var outcome: Bool?

    func answer(with waiting: CheckedContinuation<Bool, Never>) {
        let decided = lock.withLock { () -> Bool? in
            if outcome == nil { continuation = waiting }
            return outcome
        }
        if let decided { waiting.resume(returning: decided) }
    }

    @discardableResult
    func resolve(_ granted: Bool) -> Bool {
        let waiting = lock.withLock { () -> CheckedContinuation<Bool, Never>?? in
            guard outcome == nil else { return .none }
            outcome = granted
            defer { continuation = nil }
            return .some(continuation)
        }
        guard let waiting else { return false }
        waiting?.resume(returning: granted)
        return true
    }
}
