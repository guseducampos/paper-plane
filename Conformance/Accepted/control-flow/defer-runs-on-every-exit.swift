struct Tracker {
    var log: [String] = []

mutating func compute(_ value: Int) -> Int {
    log.append("start \(value)")
    defer { log.append("first defer \(value)") }
    defer { log.append("second defer \(value)") }
    guard value > 0 else { return -1 }
    if value > 10 {
        return value * 2
    }
    var total = 0
    for index in 0..<value {
        defer { total += 1 }
        if index == 2 { continue }
        if index == 4 { break }
        total += 10
    }
    log.append("total \(total)")
    return total
}

}

func counted() -> Int {
    var count = 0
    defer { count += 100 }
    count += 1
    return count
}

var tracker = Tracker()
print(tracker.compute(0), tracker.compute(20), tracker.compute(6))
print(tracker.log.joined(separator: "; "))
print(counted())

enum Problem: Error {
    case bad
}

func risky(_ fail: Bool) throws -> Int {
    if fail { throw Problem.bad }
    return 1
}

extension Tracker {
mutating func handled(_ fail: Bool) -> String {
    var state = "idle"
    defer { log.append("state was \(state)") }
    state = "loading"
    do {
        _ = try risky(fail)
        state = "done"
    } catch {
        state = "failed"
    }
    return state
}
}

tracker.log = []
let first = tracker.handled(false)
let second = tracker.handled(true)
print(first, second)
print(tracker.log)

struct Loader {
    var busy = false

    mutating func run(_ steps: [Int]) -> Int {
        busy = true
        defer { busy = false }
        var sum = 0
        for step in steps {
            switch step {
            case 0: continue
            case -1: return sum
            default: sum += step
            }
        }
        return sum
    }
}

var loader = Loader()
print(loader.run([1, 0, 2, -1, 5]), loader.busy)
