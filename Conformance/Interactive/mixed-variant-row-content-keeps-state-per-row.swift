import SwiftUI

struct Counter: View {
    let title: String
    @State private var count = 0

    var body: some View {
        Button("\(title): \(count)") { count += 1 }
    }
}

struct Listing<Title: Hashable, Row: View>: View {
    let titles: [Title]
    @ViewBuilder let row: (Title) -> Row

    var body: some View {
        VStack {
            ForEach(titles, id: \.self) { title in
                row(title)
            }
        }
    }
}

struct ContentView: View {
    @State private var titles = ["A", "B", "C"]
    @State private var added = 0

    var body: some View {
        VStack {
            Button("Drop first") { titles.removeFirst() }
            Button("Add") {
                added += 1
                titles.append("N\(added)")
            }
            Listing(titles: titles) { title in
                Counter(title: title)
            }
        }
        .frame(width: 200)
    }
}
