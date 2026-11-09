enum Load {
    case loading(Int)
    case idle
}

func describe(_ state: Load) -> Int {
    guard case .loading(let percent) = state else {
        return percent
    }
    return percent
}

print(describe(.idle))
