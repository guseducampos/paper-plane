public enum Tab: Int, Identifiable {
    case home
    case settings = 5

    public var id: Int { rawValue }
}

for tab in [Tab.home, Tab.settings] {
    print(tab.id, tab.rawValue)
}
