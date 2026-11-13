import SwiftUI

struct ContentView: View {
    let big = 1e308
    var body: some View {
        Text("a").frame(maxWidth: -.infinity)
    }
}
