final class Named {
    var name = "" {
        willSet { print("named will", newValue) }
    }
    init(name: String) {
        defer { self.name = name }
        print("named init")
    }
}

print(Named(name: "a").name)
