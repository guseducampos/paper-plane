import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack {
            Text("Large type").dynamicTypeSize(.large)
            Button("Small control") {}.controlSize(.small)
        }
        .padding()
    }
}
