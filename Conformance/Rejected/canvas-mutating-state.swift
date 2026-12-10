import SwiftUI

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        Canvas { _, _ in
            count += 1
        }
        .frame(width: 80, height: 80)
    }
}
