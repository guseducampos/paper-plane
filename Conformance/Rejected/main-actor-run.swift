import SwiftUI

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        Button("Add") {
            Task {
                await MainActor.run {
                    count += 1
                }
            }
        }
    }
}
