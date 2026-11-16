enum LoadError: Error {
    case offline
    case badStatus(Int)
    case missing(name: String)
}

struct ValidationError: Error {
    let field: String
    let code: Int
}

func attempt(_ step: Int) throws {
    switch step {
    case 0: throw LoadError.offline
    case 1: throw LoadError.badStatus(503)
    case 2: try check("")
    default: throw LoadError.missing(name: "a")
    }
}

for step in 0..<4 {
    do {
        try attempt(step)
    } catch {
        print(error)
        print("Failed: \(error)")
        let message = "\(error)"
        print(message.count)
    }
}

func check(_ text: String) throws {
    if text.isEmpty { throw ValidationError(field: "title", code: 7) }
}
