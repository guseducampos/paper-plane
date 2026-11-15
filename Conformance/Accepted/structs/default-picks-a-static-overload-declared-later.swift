struct Box {
    static func pick(_ x: Double) -> String { "Double" }
    static func make(_ v: String = pick(1)) -> String { v }
    static func pick(_ x: Int) -> String { "Int" }
}
print(Box.make())
