import SwiftUI

struct ContentView: View {
    @State private var visible = false
    @State private var count = 0

    var body: some View {
        VStack(spacing: 12) {
            Text("Count \(count)")
            Text("Faded")
                .padding()
                .background(Color.green.opacity(0.3))
                .opacity(visible ? 1 : 0)
                .onTapGesture {
                    count += 1
                    print("faded view tapped", visible)
                }
            Text("Nearly faded")
                .padding()
                .opacity(visible ? 1 : 0.01)
                .onTapGesture {
                    count += 10
                    print("nearly faded view tapped", visible)
                }
            Button("Show") { visible = true }
        }
        .padding()
    }
}
