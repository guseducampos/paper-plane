import Foundation

public protocol ScheduledWake: AnyObject {
    func cancel()
}

@MainActor
public protocol ProgramClock: AnyObject {
    var now: Duration { get }
    var date: Date { get }
    func schedule(after delay: Duration, _ fire: @escaping @MainActor () -> Void) -> ScheduledWake
}

private final class DispatchedWake: ScheduledWake {
    let item: DispatchWorkItem

    init(_ item: DispatchWorkItem) {
        self.item = item
    }

    func cancel() {
        item.cancel()
    }
}

@MainActor
public final class HostClock: ProgramClock {
    private let origin = ContinuousClock.now

    public init() {}

    public var now: Duration {
        ContinuousClock.now - origin
    }

    public var date: Date {
        Date()
    }

    public func schedule(after delay: Duration, _ fire: @escaping @MainActor () -> Void) -> ScheduledWake {
        let item = DispatchWorkItem { MainActor.assumeIsolated { fire() } }
        let nanoseconds = delay.components.seconds * 1_000_000_000 + delay.components.attoseconds / 1_000_000_000
        DispatchQueue.main.asyncAfter(deadline: .now() + .nanoseconds(Int(clamping: max(nanoseconds, 0))), execute: item)
        return DispatchedWake(item)
    }
}

private final class ManualWake: ScheduledWake {
    private let lock = NSLock()
    private var cancelled = false

    var isCancelled: Bool {
        lock.withLock { cancelled }
    }

    func cancel() {
        lock.withLock { cancelled = true }
    }
}

@MainActor
public final class ManualClock: ProgramClock {
    private struct Pending {
        let deadline: Duration
        let sequence: Int
        let wake: ManualWake
        let fire: @MainActor () -> Void
    }

    public private(set) var now: Duration = .zero
    private var pending: [Pending] = []
    private var sequence = 0
    public static let startDate = Date(timeIntervalSince1970: 1_700_000_000)

    public init() {}

    public var date: Date {
        let parts = now.components
        return Self.startDate.addingTimeInterval(Double(parts.seconds) + Double(parts.attoseconds) / 1e18)
    }

    public var scheduledCount: Int {
        pending.filter { !$0.wake.isCancelled }.count
    }

    public var nextDeadline: Duration? {
        pending.filter { !$0.wake.isCancelled }.map(\.deadline).min()
    }

    public func schedule(after delay: Duration, _ fire: @escaping @MainActor () -> Void) -> ScheduledWake {
        let wake = ManualWake()
        sequence += 1
        pending.append(Pending(deadline: now + max(delay, .zero), sequence: sequence, wake: wake, fire: fire))
        return wake
    }

    public func advance(by delay: Duration) {
        let target = now + delay
        while let next = pending.filter({ !$0.wake.isCancelled && $0.deadline <= target }).min(by: { ($0.deadline, $0.sequence) < ($1.deadline, $1.sequence) }) {
            pending.removeAll { $0.sequence == next.sequence }
            now = next.deadline
            next.fire()
        }
        pending.removeAll { $0.wake.isCancelled }
        now = target
    }
}

struct VirtualScheduler {
    private struct Sleeper {
        let task: Int
        let deadline: Int
        let sequence: Int
    }

    private var ready: [Int] = []
    private var sleepers: [Sleeper] = []
    private var now = 0
    private var sequence = 0

    mutating func enqueue(_ task: Int) {
        ready.append(task)
    }

    mutating func sleep(_ task: Int, nanoseconds: Int) {
        sequence += 1
        let (deadline, overflow) = now.addingReportingOverflow(nanoseconds)
        sleepers.append(Sleeper(task: task, deadline: overflow ? .max : deadline, sequence: sequence))
    }

    mutating func wake(_ task: Int) {
        guard let index = sleepers.firstIndex(where: { $0.task == task }) else { return }
        sleepers.remove(at: index)
        ready.append(task)
    }

    mutating func next() -> Int? {
        if !ready.isEmpty {
            return ready.removeFirst()
        }
        guard let index = sleepers.indices.min(by: { (sleepers[$0].deadline, sleepers[$0].sequence) < (sleepers[$1].deadline, sleepers[$1].sequence) }) else {
            return nil
        }
        let sleeper = sleepers.remove(at: index)
        now = max(now, sleeper.deadline)
        return sleeper.task
    }
}
