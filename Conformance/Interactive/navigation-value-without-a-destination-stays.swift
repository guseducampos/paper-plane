import SwiftUI

struct ContentView: View {
    @State private var taps = 0

    var body: some View {
        NavigationStack {
            VStack {
                Text("Root \(taps)")
                NavigationLink("Go", value: 1)
                Button("Tap") {
                    taps += 1
                    print("tap \(taps)")
                }
            }
            .padding()
            .onAppear { print("root appear") }
            .onDisappear { print("root disappear") }
        }
    }
}
