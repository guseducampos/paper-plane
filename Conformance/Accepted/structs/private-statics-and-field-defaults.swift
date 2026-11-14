struct Item {
    private static let base = 10
    static let doubled = base * 2
    private let secret: Int

    static func make() -> Item {
        Item(secret: base)
    }

    var reveal: Int { secret + Self.base }
}

struct S {
    var x = S.b
    static let b = 2
}

enum Theme {
    case light, dark
    static let preferred: Theme = .dark
    private static func describe(_ theme: Theme) -> String {
        theme == .light ? "light" : "dark"
    }
    static var summary: String { describe(preferred) }
}

print(Item.doubled, Item.make().reveal)
print(S().x, S.b)
print(Theme.summary)
let made: Item = .make()
print(made.reveal)
