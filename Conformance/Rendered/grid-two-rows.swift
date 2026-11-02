import SwiftUI

struct ContentView: View {
    var body: some View {
        Grid { GridRow { Text("a"); Text("long b") }; GridRow { Text("long c"); Text("d") } }
    }
}
