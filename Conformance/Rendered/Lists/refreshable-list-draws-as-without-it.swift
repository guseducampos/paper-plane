import SwiftUI

struct ContentView: View {
    @State private var items = [1, 2]

    var body: some View {
        HStack(alignment: .top) {
            List(items, id: \.self) { item in
                Text("Row \(item)")
            }
            .frame(width: 140, height: 120)
            .refreshable {
                items.append(3)
            }
            List(items, id: \.self) { item in
                Text("Row \(item)")
            }
            .frame(width: 140, height: 120)
        }
    }
}
