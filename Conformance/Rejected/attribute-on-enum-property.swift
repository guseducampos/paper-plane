enum Color {
    case red
    @available(*, deprecated) var name: String { "red" }
}
print(Color.red.name)
