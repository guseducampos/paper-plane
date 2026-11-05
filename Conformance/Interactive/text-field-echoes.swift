import SwiftUI

struct ContentView: View {
    @State private var name = ""

    var body: some View {
        VStack {
            TextField("Name", text: $name)
            Text("Hello, \(name)")
        }
        .frame(width: 240)
    }
}
