import SwiftUI

struct ContentView: View {
    @State private var names: [String] = []

    var body: some View {
        VStack {
            Text("Names: \(names.count)")
            Button("Add") { names.append("x") }
        }
    }
}
