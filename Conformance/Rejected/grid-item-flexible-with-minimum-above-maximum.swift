import SwiftUI

struct ContentView: View {
    let size = 40.0

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(minimum: 50, maximum: 10))]) { Text("a") }
    }
}
