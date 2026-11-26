protocol Describer {
    func describe() -> String
}
extension Describer {
    func describe() -> String { "default" }
}
struct Thing: Describer {
    func describe(_ times: Int = 1) -> String { "own" }
}
func show<T: Describer>(_ value: T) -> String {
    value.describe()
}
let boxed: any Describer = Thing()
print(show(Thing()))
print(boxed.describe())
