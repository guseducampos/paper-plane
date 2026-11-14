enum Offset: Int, CaseIterable {
    case below = -2
    case next
    case zero = 0x10
    case after
}

enum Keyword: String, CaseIterable {
    case `default`
    case `class` = "klass"
    case plain
}

for value in Offset.allCases {
    print(value.rawValue)
}
for word in Keyword.allCases {
    print(word.rawValue)
}
