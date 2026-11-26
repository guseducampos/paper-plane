import SwiftUI

struct Pair: View {
    let name: String

    var body: some View {
        Text(name)
        Text(name.uppercased())
            .foregroundStyle(.secondary)
    }
}

struct Card<Content: View>: View {
    let content: Content

    var body: some View {
        Text("Card")
            .bold()
        content
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 8) {
            List {
                Pair(name: "row")
                Text("after")
            }
            .frame(height: 110)
            Form {
                Pair(name: "form")
            }
            .frame(height: 80)
            Button {
            } label: {
                Pair(name: "label")
            }
            Card(content: Pair(name: "card"))
            HStack {
                Pair(name: "left")
                    .background(Color.yellow)
            }
        }
        .frame(width: 240)
        .padding()
    }
}
