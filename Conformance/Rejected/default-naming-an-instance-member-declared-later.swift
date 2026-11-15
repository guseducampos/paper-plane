func label() -> String { "global" }
struct Box {
    static func make(_ text: String = label()) -> String { text }
    func label() -> String { "member" }
}
print(Box.make())
