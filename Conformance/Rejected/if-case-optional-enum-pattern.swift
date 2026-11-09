enum Load {
    case idle
    case busy
}

let maybe: Load? = .idle
if case .idle? = maybe {
    print(1)
}
