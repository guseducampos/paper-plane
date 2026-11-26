protocol Named {
    var name: String { get }
}

struct Person: Named {
    fileprivate let name: String
}
print(Person(name: "a").name)
