struct Box {
    static func a(_ x: Int = b()) -> Int { x }
    static func b(_ y: Int = a()) -> Int { y }
}
print(Box.a())
