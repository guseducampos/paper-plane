enum Load {
    case loading(Int?)
    case idle
}

let state = Load.loading(3)
if case .loading(let percent?) = state {
    print(percent)
}
