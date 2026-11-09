enum Load {
    case loading(Int)
    case idle
}

let state = Load.loading(3)
if case .loading(var percent) = state {
    percent += 1
    print(percent)
}
