struct Printer {
    func show(_ value: Int) -> String {
        "int \(value)"
    }

    func show<T>(_ value: T) -> String {
        "any \(value)"
    }
}

print(Printer().show(1))
