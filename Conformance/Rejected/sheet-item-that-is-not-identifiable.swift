import SwiftUI

struct ContentView: View {
    @State private var selected: Int? = nil
    var body: some View {
        Text("Main")
            .sheet(item: $selected) { number in
                Text("\(number)")
            }
    }
}
