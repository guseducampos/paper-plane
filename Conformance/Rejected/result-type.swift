enum LoadError: Error {
    case offline
}

let outcome: Result<Int, LoadError> = .failure(.offline)
print("made")
