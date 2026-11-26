protocol Named {
    var name: String { get }
}

struct Person: Named {
    let name: String
}

func greet(_ item: some Named) -> String {
    "hi " + item.name
}
print(greet(Person(name: "a")))
