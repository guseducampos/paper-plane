func fallback() -> Int { 1 }
struct Box {
    static func fallback() -> Int { 2 }
    static func make(_ value: Int = fallback()) -> Int { value }
}
print(Box.make())
