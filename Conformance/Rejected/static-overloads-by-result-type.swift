struct Maker {
    static func make() -> Int { 1 }
    static func make() -> String { "a" }
}
let number: Int = Maker.make()
print(number)
