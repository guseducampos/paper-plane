protocol Describer {
    func describe() -> String
}
extension Describer {
    func describe() -> String { "default" }
}
struct Thing: Describer {
    func describe(_ times: Int = 1) -> String { "own" }
}
print(Thing().describe())
