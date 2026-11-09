enum Load {
    case loading(Int)
    case idle
}

let state = Load.idle
if case .loading(let percent) = state {
    print(percent)
} else {
    print(percent)
}
