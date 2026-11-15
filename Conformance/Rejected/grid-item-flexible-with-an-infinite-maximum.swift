import SwiftUI

struct ContentView: View {
    let size = 40.0

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(maximum: .infinity))]) { Text("a") }
    }
}
