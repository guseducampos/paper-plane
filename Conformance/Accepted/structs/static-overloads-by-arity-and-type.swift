struct Maker {
    static func make() -> Int { 1 }
    static func make(_ seed: Int) -> Int { seed }
    static let scale = 1
    static func scale(_ value: Int) -> Int { value * 2 }
    static func label(_ value: Int) -> String { "int" }
    static func label(_ value: String) -> String { "string" }
}
print(Maker.make(), Maker.make(4), Maker.scale, Maker.scale(2), Maker.label(1), Maker.label("a"))
