protocol Named {
    var name: String { get }
}

@MainActor final class Store: Named {
    var name = "a"
}
print("never")
