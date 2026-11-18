import SwiftUI

struct ContentView: View {
    let size = 40.0

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: size))]) { Text("a") }
    }
}
