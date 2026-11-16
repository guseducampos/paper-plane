import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Text("Welcome")
                    .font(.title)
                Text("A stack with a title")
            }
            .padding()
            .navigationTitle("Home")
        }
    }
}
