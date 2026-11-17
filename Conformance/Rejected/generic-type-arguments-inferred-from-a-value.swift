enum LoadState<Value> {
    case idle
    case loaded(Value)
}

let state = LoadState.loaded(3)
if case .loaded(let value) = state {
    print(value)
}
