enum Tab: Identifiable {
    case home
    case settings

    var id: Tab { self }
}

let tabs: [Tab] = [.home, .settings]
print(tabs.map { $0.id == .home })
