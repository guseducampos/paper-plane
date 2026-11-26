protocol Named {
    var name: String { get }
}

private struct Person: Named {
    fileprivate let name: String
}

private struct Robot: Named {
    fileprivate var name: String { "robot" }
}

let people: [any Named] = [Person(name: "ann"), Robot()]
print(people.map { $0.name })
