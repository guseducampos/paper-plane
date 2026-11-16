import SwiftUI

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        Button("Later") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                count += 1
            }
        }
    }
}
