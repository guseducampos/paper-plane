@MainActor protocol Named {
    var name: String { get }
}

struct Person: Named {
    let name: String
}
print("never")
