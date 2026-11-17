enum LoadState<Value> {
    case idle
    case loaded(Value)
}

extension LoadState {
    var isIdle: Bool {
        if case .idle = self { return true }
        return false
    }
}

let state: LoadState<Int> = .idle
print(state.isIdle)
