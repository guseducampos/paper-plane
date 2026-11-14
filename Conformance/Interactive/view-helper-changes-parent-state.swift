import SwiftUI

struct ContentView: View {
    @State private var count = 0

    var controls: some View {
        HStack {
            Button("Add") {
                count += 1
            }
            Button("Reset") {
                count = 0
            }
        }
    }

    func label(_ prefix: String) -> some View {
        Text("\(prefix) \(count)")
    }

    var body: some View {
        VStack {
            controls
            label("Count")
        }
        .padding()
    }
}
