import EngineBytecode
import EngineVM
import Foundation

struct TimerConnection {
    let intervalNanoseconds: Int
    let origin: Duration
    var action: Int
    var wake: ScheduledWake?
    var isTickQueued = false
}

final class TimerHub {
    var connections: [Int: TimerConnection] = [:]
    var stoppedKeys: Set<Int> = []
    var mayStart = false
    var recentTicks: [Duration] = []

    func cancelAll() {
        for connection in connections.values {
            connection.wake?.cancel()
        }
        connections = [:]
    }
}

enum TimerTickStart {
    case skip
    case run(action: Int)
    case stop(RuntimeTrap)
}

private func nanoseconds(_ duration: Duration) -> Int {
    let parts = duration.components
    let seconds = Int(parts.seconds)
    let (whole, overflow) = seconds.multipliedReportingOverflow(by: 1_000_000_000)
    guard !overflow else { return seconds < 0 ? .min : .max }
    return whole.addingReportingOverflow(Int(parts.attoseconds / 1_000_000_000)).partialValue
}

func timerIntervalNanoseconds(_ seconds: Double) -> Int {
    guard seconds.isFinite else { return Int(largestTimerInterval * 1e9) }
    return Int((min(max(seconds, smallestTimerInterval), largestTimerInterval) * 1e9).rounded())
}

extension ProgramSession {
    @MainActor
    private func stopCancelledTimers() {
        for key in machine.takeCancelledTimers() {
            timerHub.stoppedKeys.insert(key)
            stopTimer(key)
        }
    }

    @MainActor
    func updateTimers() {
        stopCancelledTimers()
        guard isShowingProgram else {
            timerHub.cancelAll()
            return
        }
        guard timerHub.mayStart else { return }
        var present: Set<Int> = []
        for receiver in machine.timerReceivers where !timerHub.stoppedKeys.contains(receiver.key) {
            present.insert(receiver.key)
            if timerHub.connections[receiver.key] == nil {
                timerHub.connections[receiver.key] = TimerConnection(
                    intervalNanoseconds: timerIntervalNanoseconds(receiver.interval),
                    origin: clock.now,
                    action: receiver.action
                )
            } else {
                timerHub.connections[receiver.key]?.action = receiver.action
            }
            scheduleNextTick(receiver.key)
        }
        for key in timerHub.connections.keys where !present.contains(key) {
            stopTimer(key)
        }
    }

    @MainActor
    private func stopTimer(_ key: Int) {
        timerHub.connections.removeValue(forKey: key)?.wake?.cancel()
    }

    @MainActor
    private func scheduleNextTick(_ key: Int) {
        guard var connection = timerHub.connections[key], connection.wake == nil, !connection.isTickQueued else { return }
        let now = clock.now
        let elapsed = max(nanoseconds(now - connection.origin), 0)
        let periods = elapsed / connection.intervalNanoseconds + 1
        let (offset, overflow) = connection.intervalNanoseconds.multipliedReportingOverflow(by: periods)
        let delay = overflow ? Duration.seconds(largestTimerInterval) : connection.origin + .nanoseconds(offset) - now
        connection.wake = clock.schedule(after: delay) { [weak self] in
            self?.timerFired(key)
        }
        timerHub.connections[key] = connection
    }

    @MainActor
    private func timerFired(_ key: Int) {
        guard timerHub.connections[key] != nil else { return }
        timerHub.connections[key]?.wake = nil
        timerHub.connections[key]?.isTickQueued = true
        deliverTimerTick(key)
    }

    @MainActor
    func beginTimerTick(_ key: Int) -> TimerTickStart {
        stopCancelledTimers()
        guard let connection = timerHub.connections[key], connection.isTickQueued else { return .skip }
        timerHub.connections[key]?.isTickQueued = false
        let now = clock.now
        timerHub.recentTicks.append(now)
        let windowStart = now - .seconds(1)
        if let firstKept = timerHub.recentTicks.firstIndex(where: { $0 > windowStart }) {
            timerHub.recentTicks.removeFirst(firstKept)
        }
        if timerHub.recentTicks.count > maximumTimerTicksPerSecond {
            return .stop(RuntimeTrap(reason: TrapReason.tooManyTimerTicks.message, line: 0, cause: .tooManyTimerTicks))
        }
        machine.setTimerFireDate(clock.date)
        return .run(action: connection.action)
    }
}
