import SwiftUI

struct ContentView: View {
    @State private var selected: Int?

    var body: some View {
        NavigationStack {
            Button("Show") { selected = 1 }
                .navigationDestination(item: $selected) { (number: Int) in
                    Text("Detail \(number)")
                }
        }
    }
}
