enum Load {
    case idle
    case loading(Int)
    case done(String, Int)
}

func describe(_ state: Load) -> String {
    if case .idle = state {
        return "idle"
    }
    if case .loading(let percent) = state, percent >= 50 {
        return "almost \(percent)"
    }
    if case let .loading(percent) = state {
        return "loading \(percent)"
    }
    guard case .done(let name, _) = state else {
        return "unknown"
    }
    return "done \(name)"
}

func grade(_ score: Int) -> String {
    if case 90...100 = score {
        return "A"
    } else if case 70..<90 = score {
        return "B"
    }
    return "C"
}

var queue = [Load.loading(10), Load.loading(80), Load.done("report", 3), Load.idle]
for state in queue {
    print(describe(state))
}
print(grade(95), grade(70), grade(10))

var index = 0
while case .loading(let percent) = queue[index] {
    print("step", percent)
    index += 1
}
print("stopped at", index)

let pair = Load.done("x", 7)
if case .done(_, 7) = pair {
    print("seven")
}
if case .done("y", _) = pair {
    print("y")
} else {
    print("not y")
}
queue.append(.idle)
print(queue.count)
if case .done(let name, 8) = pair {
    print("eight", name)
} else if case .done(let name, let count) = pair {
    print("other", name, count)
}
