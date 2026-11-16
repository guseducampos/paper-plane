enum LoadError: Error {
    case offline
}

do {
    throw LoadError.offline
} catch {
    if let load = error as? LoadError {
        print(load)
    }
}
