import SwiftUI

struct ContentView: View {
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 10), spacing: -10)]) { Text("a") }
    }
}
