import SwiftUI

struct ContentView: View {
    @State private var count = 0

    func reset() {
        count = 0
    }

    var body: some View {
        VStack {
            Button {
                count += 1
            } label: {
                HStack {
                    Image(systemName: "plus")
                    Text("Add")
                }
            }
            Button("Reset", action: reset)
            Button(action: reset) {
                Text("Reset again")
            }
            Text("Count \(count)")
        }
        .padding()
    }
}
