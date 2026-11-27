import SwiftUI

struct ContentView: View {
    @State private var selected = 1

    var body: some View {
        NavigationStack {
            Button("Show") { selected = 2 }
                .navigationDestination(item: $selected) { number in
                    Text("Number \(number)")
                }
        }
    }
}
