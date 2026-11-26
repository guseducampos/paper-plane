protocol Named {
    var name: String { get }
}
extension Named {
    func summary() -> String { "named " + name }
}
struct Person: Named {
    let name: String
    var summary: String { "person " + name }
}
let someone: any Named = Person(name: "a")
print(someone.summary(), Person(name: "b").summary)
