struct Box<T> {
    var value: T

    func pair<T>(_ other: T) -> String {
        "\(value) \(other)"
    }
}

print(Box<Int>(value: 1).pair("a"))
