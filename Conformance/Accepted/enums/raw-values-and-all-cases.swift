enum Theme: String, CaseIterable {
    case light
    case dark = "Dark mode"
    case system
}

enum Level: Int, CaseIterable {
    case low = 1
    case medium
    case high = 10
    case max
}

enum Size: Int {
    case small
    case large
}

enum Direction: CaseIterable {
    case north, south, east, west
}

for theme in Theme.allCases {
    print(theme.rawValue)
}
for level in Level.allCases {
    print(level.rawValue)
}
print(Size.small.rawValue, Size.large.rawValue)
print(Direction.allCases.count)
let picked = Theme.dark
print(picked.rawValue.uppercased())
let names = Theme.allCases.map { $0.rawValue }
print(names)
print(Level.allCases.filter { $0.rawValue > 2 }.count)
