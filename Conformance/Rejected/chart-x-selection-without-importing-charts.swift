import SwiftUI

struct ContentView: View {
    @State private var selected: Int?

    var body: some View {
        Text("Plot")
            .chartXSelection(value: $selected)
    }
}
