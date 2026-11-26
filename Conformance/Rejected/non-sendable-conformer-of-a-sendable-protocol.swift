protocol Named: Sendable {
    var name: String { get }
}

final class Box: Named {
    var name = "a"
}
print(Box().name)
