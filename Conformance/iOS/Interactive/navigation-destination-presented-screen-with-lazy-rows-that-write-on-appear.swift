import SwiftUI

struct Row: View {
    let number: Int
    @State private var seen = false

    var body: some View {
        Text(seen ? "Row \(number) seen" : "Row \(number) new")
            .onAppear { seen = true }
    }
}

struct Rows: View {
    var body: some View {
        List {
            ForEach(0..<6, id: \.self) { number in
                Row(number: number)
            }
        }
    }
}

struct ContentView: View {
    @State private var showing = false

    var body: some View {
        NavigationStack {
            Button("Show rows") { showing = true }
                .navigationDestination(isPresented: $showing) { Rows() }
        }
        .frame(width: 320, height: 400)
    }
}
