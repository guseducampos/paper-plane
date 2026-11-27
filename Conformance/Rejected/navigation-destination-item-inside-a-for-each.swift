import SwiftUI

struct ContentView: View {
    @State private var selected: Int?

    var body: some View {
        NavigationStack {
            VStack {
                ForEach(0..<3) { number in
                    Button("Row \(number)") { selected = number }
                        .navigationDestination(item: $selected) { value in
                            Text("Detail \(value)")
                        }
                }
            }
        }
    }
}
