import SwiftUI

let name = "star.fill"

struct ContentView: View {
    var body: some View {
        Label("Favorite", systemImage: name.prefix(4))
    }
}
