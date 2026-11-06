import SwiftUI

struct Badge: View {
    let count: Int?
    let label: String?

    var body: some View {
        if let count, count > 2, let label {
            Text("\(label): \(count)")
                .bold()
        } else if let count {
            Text("Only \(count)")
        } else {
            Text("Nothing")
                .italic()
        }
    }
}

struct ContentView: View {
    var body: some View {
        VStack {
            Badge(count: 5, label: "Many")
            Badge(count: 1, label: "Few")
            Badge(count: nil, label: "None")
            Badge(count: 7, label: nil)
        }
        .padding()
    }
}
