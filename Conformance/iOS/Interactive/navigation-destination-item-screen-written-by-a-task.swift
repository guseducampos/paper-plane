import SwiftUI

struct Detail: View {
    let number: Int
    @State private var phase = "Waiting"

    var body: some View {
        Text("\(phase) \(number)")
            .task {
                try? await Task.sleep(for: .milliseconds(20))
                phase = "Done"
            }
    }
}

struct ContentView: View {
    @State private var number: Int?

    var body: some View {
        NavigationStack {
            Button("Show") { number = 7 }
                .navigationDestination(item: $number) { value in Detail(number: value) }
        }
        .frame(width: 320, height: 200)
    }
}
