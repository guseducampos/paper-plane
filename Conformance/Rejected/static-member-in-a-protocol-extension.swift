protocol Named {
    var name: String { get }
}

extension Named {
    static var kind: String { "named" }
}

struct Person: Named {
    let name: String
}
print(Person.kind)
