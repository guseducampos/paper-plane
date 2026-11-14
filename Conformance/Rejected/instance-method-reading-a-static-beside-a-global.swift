let limit = 1

struct Box {
    static let limit = 3
    func check() -> Int { limit }
}
print(Box().check())
