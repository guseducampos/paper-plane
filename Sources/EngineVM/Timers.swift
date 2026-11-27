import EngineBytecode
import Foundation

public struct TimerReceiver: Sendable, Equatable {
    public let key: Int
    public let action: Int
    public let interval: Double
}

struct TimerState {
    var receivers: [TimerReceiver] = []
    var pendingReceivers: [TimerReceiver] = []
    var cancelledKeys: Set<Int> = []
    var fireDate = 0.0
}

extension Machine {
    public var timerReceivers: [TimerReceiver] {
        timers.receivers
    }

    public func takeCancelledTimers() -> [Int] {
        defer { timers.cancelledKeys = [] }
        return timers.cancelledKeys.sorted()
    }

    public func setTimerFireDate(_ date: Date) {
        timers.fireDate = date.timeIntervalSinceReferenceDate
    }

    func recordTimerReceiver(_ arguments: [ViewArgument?]) {
        guard arguments.count == 4, case .action(let action)? = arguments[1], case .int(let key)? = arguments[2],
              case .double(let interval)? = arguments[3] else { return }
        if timers.pendingReceivers.contains(where: { $0.key == key }) {
            setViewTreeProblem(.timerReceivedTwice)
            return
        }
        timers.pendingReceivers.append(TimerReceiver(key: key, action: action, interval: interval))
    }

    func publishTimerReceivers() {
        timers.receivers = timers.pendingReceivers
        timers.pendingReceivers = []
    }

    func performTimerOperation(_ operation: LibraryOperation, _ registers: LibraryRegisters) -> TrapReason? {
        switch operation {
        case .timerFireDate:
            registers.resultRaw[0] = Int(Int64(bitPattern: timers.fireDate.bitPattern))
        case .cancelTimer:
            timers.cancelledKeys.insert(registers.raw[0])
        default:
            return nil
        }
        return nil
    }
}
