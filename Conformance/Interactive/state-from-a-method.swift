import SwiftUI

struct ContentView: View {
    @State private var total = 1

    func doubled() {
        total = total * 2
    }

    var body: some View {
        VStack {
            Text("Total \(total)")
            Button("Double") { doubled() }
        }
    }
}
