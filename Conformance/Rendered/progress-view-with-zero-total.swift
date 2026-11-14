import SwiftUI

struct ContentView: View {
    let zero = 0.0

    var body: some View {
        VStack(spacing: 12) {
            ProgressView(value: zero, total: zero)
            ProgressView("Nothing to do", value: zero, total: zero)
            ProgressView(value: 2, total: zero)
        }
        .padding()
        .frame(width: 280)
    }
}
