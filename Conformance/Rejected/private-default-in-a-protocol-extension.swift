protocol Counter {
    func count() -> Int
}
extension Counter {
    private func count() -> Int { 1 }
}
struct One: Counter {}
print(One().count())
