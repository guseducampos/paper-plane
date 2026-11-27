import SwiftUI

struct ContentView: View {
    @State private var selected: [Int]?

    var body: some View {
        NavigationStack {
            Button("Show") { selected = [1, 2] }
                .navigationDestination(item: $selected) { numbers in
                    Text("Count \(numbers.count)")
                }
        }
    }
}
