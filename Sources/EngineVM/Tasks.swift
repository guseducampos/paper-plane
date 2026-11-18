import EngineBytecode

let savedStackFunction: Int32 = -4
let savedFrameWords = 4
public let mainTaskID = 0

struct Suspension {
    let nanoseconds: Int
    let resultRegister: Int
}

struct SavedStack {
    let storage: Ref
    let frameCount: Int
    let rawExtent: Int
    let refExtent: Int
    let offset: Int
}

enum TaskProgress {
    case notStarted(closure: Ref)
    case running
    case suspended(SavedStack, resultRegister: Int)
}

struct TaskRecord {
    var progress: TaskProgress
    var isCancelled = false
}

public enum TaskStart: Sendable, Equatable {
    case started
    case unknown
}

extension Machine {
    public var remainingSteps: Int {
        max(limits.maximumSteps - stepsUsed, 0)
    }

    public var liveTaskCount: Int {
        tasks.keys.filter { $0 != mainTaskID }.count
    }

    public func takeCreatedTasks() -> [Int] {
        defer { createdTasks = [] }
        return createdTasks
    }

    public func takeCancelledTasks() -> [Int] {
        defer { cancelledTasks = [] }
        return cancelledTasks
    }

    public var pendingSleep: Int {
        suspension.nanoseconds
    }

    public func isTaskCancelled(_ id: Int) -> Bool {
        tasks[id]?.isCancelled ?? false
    }

    public func isTaskSuspended(_ id: Int) -> Bool {
        if case .suspended? = tasks[id]?.progress { return true }
        return false
    }

    public func isTaskRunning(_ id: Int) -> Bool {
        if case .running? = tasks[id]?.progress { return true }
        return false
    }

    public func hasTask(_ id: Int) -> Bool {
        tasks[id] != nil
    }

    public func makeTask(fromAction index: Int) -> Int? {
        guard let closure = recordedClosure(index, isShape: false), liveTaskCount < maximumLiveTasks else { return nil }
        retain(closure)
        return registerTask(closure)
    }

    func registerTask(_ closure: Ref) -> Int {
        let id = nextTaskID
        nextTaskID += 1
        tasks[id] = TaskRecord(progress: .notStarted(closure: closure))
        return id
    }

    public func cancelTask(_ id: Int) {
        guard tasks[id] != nil, tasks[id]?.isCancelled == false else { return }
        tasks[id]?.isCancelled = true
        cancelledTasks.append(id)
    }

    public func beginTask(_ id: Int, allowingSteps steps: Int) -> Bool {
        guard let record = tasks[id] else { return false }
        switch record.progress {
        case .running:
            return false
        case .notStarted(let closure):
            guard let invoker = program.taskInvoker else { return false }
            allowSteps(steps)
            beginCall(function: invoker)
            replaceFirstReference(with: closure)
        case .suspended(let stack, let resultRegister):
            allowSteps(steps)
            restoreStack(stack)
            writeRaw(record.isCancelled ? 1 : 0, at: resultRegister)
        }
        tasks[id]?.progress = .running
        currentTask = id
        return true
    }

    public func suspendCurrentTask() -> Bool {
        let id = currentTask ?? mainTaskID
        let stack = saveStack()
        guard !heap.isOverLimit else {
            heap.release(stack.storage)
            tasks[id] = nil
            return false
        }
        tasks[id, default: TaskRecord(progress: .running)].progress = .suspended(stack, resultRegister: suspension.resultRegister)
        currentTask = nil
        return true
    }

    public func finishCurrentTask() {
        if let id = currentTask {
            tasks[id] = nil
        }
        currentTask = nil
    }

    func releaseTasks() {
        for record in tasks.values {
            switch record.progress {
            case .notStarted(let closure): heap.release(closure)
            case .suspended(let stack, _): heap.release(stack.storage)
            case .running: break
            }
        }
        tasks = [:]
        currentTask = nil
        releaseTapeInProgress()
    }

    func performTaskOperation(_ operation: LibraryOperation, _ registers: LibraryRegisters) -> TrapReason? {
        switch operation {
        case .startTask:
            guard liveTaskCount < maximumLiveTasks else { return .tooManyTasks }
            let closure = registers.refs[0]
            retain(closure)
            let id = registerTask(closure)
            createdTasks.append(id)
            registers.resultRaw[0] = id
        case .cancelTask:
            cancelTask(registers.raw[0])
        case .taskIsCancelled:
            registers.resultRaw[0] = currentTask.map(isTaskCancelled) == true ? 1 : 0
        case .durationNanoseconds:
            let nanoseconds = registers.double(0)
            guard nanoseconds.isFinite else { return .invalidNumericConversion }
            registers.resultRaw[0] = Int(min(max(nanoseconds, 0), maximumSleepNanoseconds).rounded(.towardZero))
        default:
            return nil
        }
        return nil
    }
}

let maximumSleepNanoseconds = 1e18
