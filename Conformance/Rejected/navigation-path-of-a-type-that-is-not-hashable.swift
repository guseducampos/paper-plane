import SwiftUI

struct Plain {
    let number: Int
}

struct ContentView: View {
    @State private var path: [Plain] = []
    var body: some View {
        NavigationStack(path: $path) {
            Text("Root")
        }
    }
}
