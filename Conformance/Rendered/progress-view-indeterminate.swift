import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 12) {
            ProgressView("Loading")
            ProgressView {
                Text("Fetching")
            }
        }
        .padding()
        .frame(width: 280)
    }
}
