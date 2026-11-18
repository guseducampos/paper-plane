import SwiftUI

struct ContentView: View {
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 80, maximum: 40))]) { Text("a") }
    }
}
