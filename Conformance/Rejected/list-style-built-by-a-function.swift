import SwiftUI

struct ContentView: View {
    @State private var on = true

    var body: some View {
        List { Text("a") }.listStyle(.inset(alternatesRowBackgrounds: true))
    }
}
