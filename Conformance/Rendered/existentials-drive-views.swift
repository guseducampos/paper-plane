import SwiftUI

protocol Badge {
    var title: String { get }
    var count: Int { get }
}

extension Badge {
    var caption: String { "\(title): \(count)" }
}

struct Stars: Badge {
    let count: Int
    var title: String { "Stars" }
}

struct Forks: Badge {
    let count: Int
    let title = "Forks"
}

struct BadgeRow: View {
    let badge: any Badge

    var body: some View {
        HStack {
            Text(badge.title)
            Text(badge.caption).foregroundStyle(.secondary)
        }
    }
}

struct ContentView: View {
    let badges: [any Badge] = [Stars(count: 12), Forks(count: 3)]

    var body: some View {
        VStack(alignment: .leading) {
            ForEach(badges.indices, id: \.self) { index in
                BadgeRow(badge: badges[index])
            }
            ForEach(badges, id: \.title) { badge in
                Text(badge.caption)
            }
        }
        .padding()
    }
}
