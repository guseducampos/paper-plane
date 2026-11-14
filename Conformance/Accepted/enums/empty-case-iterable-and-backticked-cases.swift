enum Empty: CaseIterable {}

enum Keyword: String, CaseIterable {
    case `default`
    case `class`
}

print(Empty.allCases.count)
print(Keyword.default.rawValue, Keyword.allCases.count)
let picked: Keyword = .class
print(picked == .class)
