enum Theme: String, CaseIterable {
    case light
    case dark

    var rawValue: String {
        switch self {
        case .light: return "L"
        case .dark: return "D"
        }
    }
}

for theme in Theme.allCases {
    print(theme.rawValue)
}
