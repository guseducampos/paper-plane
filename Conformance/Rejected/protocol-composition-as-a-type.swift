protocol Named {
    var name: String { get }
}

protocol Aged {
    var age: Int { get }
}

struct Person: Named, Aged {
    let name: String
    let age: Int
}

let person: any Named & Aged = Person(name: "a", age: 1)
print(person.name)
