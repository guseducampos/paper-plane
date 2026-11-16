import SwiftUI

struct ContentView: View {
    @State private var path = 0
    var body: some View {
        NavigationStack(path: $path) {
            Text("Root")
        }
    }
}
