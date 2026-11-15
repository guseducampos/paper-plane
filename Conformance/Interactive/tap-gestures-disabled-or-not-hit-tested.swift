import SwiftUI

struct ContentView: View {
    @State private var enabled = false
    @State private var count = 0

    var body: some View {
        VStack(spacing: 12) {
            Text("Count \(count)")
            Text("Disabled")
                .padding()
                .background(Color.gray.opacity(0.3))
                .onTapGesture {
                    count += 1
                    print("disabled view tapped")
                }
                .disabled(!enabled)
            Text("Not hit tested")
                .padding()
                .background(Color.blue.opacity(0.3))
                .onTapGesture {
                    count += 10
                    print("hit-tested view tapped")
                }
                .allowsHitTesting(enabled)
            Button("Enable") { enabled = true }
        }
        .padding()
    }
}
