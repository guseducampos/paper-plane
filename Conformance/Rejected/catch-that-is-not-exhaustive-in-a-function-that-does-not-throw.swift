enum Failure: Error {
    case broken
    case lost
}

func work() throws -> Int {
    throw Failure.lost
}

func caller() {
    do {
        print(try work())
    } catch Failure.broken {
        print("broken")
    }
}

caller()
