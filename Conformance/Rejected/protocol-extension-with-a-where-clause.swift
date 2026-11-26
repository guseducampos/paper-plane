protocol Named {
    var name: String { get }
}

struct Person: Named {
    let name: String
}

extension Named where Self == Person {
    func greet() -> String { "hi \(name)" }
}
print(Person(name: "a").greet())
