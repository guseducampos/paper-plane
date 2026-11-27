import SwiftUI

struct ContentView: View {
    let name = "Ada"
    var body: some View {
        Text("Hello \(name, format: .number)")
    }
}
