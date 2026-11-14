import SwiftUI

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        let step = count < 3 ? 1 : 10
        VStack {
            let title = "Add \(step)"
            Button(title) {
                count += step
            }
            Text("Count \(count)")
        }
        .padding()
    }
}
