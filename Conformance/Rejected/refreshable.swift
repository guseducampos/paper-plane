import SwiftUI

struct ContentView: View {
    @State private var items = [1, 2]

    var body: some View {
        List(items, id: \.self) { item in
            Text("\(item)")
        }
        .refreshable {
            items.append(3)
        }
    }
}
