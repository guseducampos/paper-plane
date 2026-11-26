protocol Named {
    var name: String { get }
    func greeting() -> String
}

extension Named {
    func greeting() -> String { "hello \(name)" }
    func shout() -> String { name.uppercased() }
}

struct Person: Named {
    let name: String
}

struct Robot: Named {
    let serial: Int
    var name: String { "robot \(serial)" }
    func greeting() -> String { "beep \(serial)" }
}

func greetAll<T: Named>(_ items: [T]) -> [String] {
    items.map { $0.greeting() + "/" + $0.shout() }
}

func longest<T: Named>(_ first: T, _ second: T) -> T {
    first.name.count >= second.name.count ? first : second
}

func describe<T: Named>(_ item: T) -> String {
    item.name + ": " + item.greeting()
}

print(greetAll([Person(name: "ann"), Person(name: "bob")]))
print(greetAll([Robot(serial: 1)]))
print(longest(Person(name: "al"), Person(name: "beth")).name)
print(longest(Robot(serial: 7), Robot(serial: 12)).serial)
print(describe(Robot(serial: 3)), describe(Person(name: "cy")))
