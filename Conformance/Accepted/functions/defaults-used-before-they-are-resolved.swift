struct Box {
    static let first = make()
    static func make(_ v: Int = seed()) -> Int { v }
    static func seed() -> Int { 7 }
}
func outer(_ v: Int = inner()) -> Int { v }
func inner(_ w: Int = 5) -> Int { w * 2 }
print(Box.first, outer())
