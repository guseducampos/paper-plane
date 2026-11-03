import SwiftUI

struct ContentView: View {
    @State private var count = 0
    @State private var names: [String] = []

    func me() -> ContentView { self }

    var body: some View {
        VStack {
            Text("\(count) \(names.count)")
            Button("Add") {
                me().count = 4
                me().names.append("x")
            }
        }
    }
}
