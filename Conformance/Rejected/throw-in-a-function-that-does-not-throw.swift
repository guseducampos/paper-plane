enum Failure: Error {
    case broken
}

func check(_ value: Int) {
    if value < 0 {
        throw Failure.broken
    }
    print(value)
}

check(1)
