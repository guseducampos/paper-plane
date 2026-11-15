func fallback() -> Int { 1 }
struct Box {
    static func make(_ value: Int = fallback()) -> Int { value }
    static func fallback() -> Int { 2 }
}
print(Box.make())
