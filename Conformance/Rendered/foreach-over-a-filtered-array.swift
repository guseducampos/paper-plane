import SwiftUI

struct ContentView: View {
    let items = ["Apple", "Banana", "Cherry", "Avocado"]

    var body: some View {
        VStack(alignment: .leading) {
            ForEach(items.filter { $0.hasPrefix("A") }, id: \.self) { item in
                Text(item)
            }
            Text("Total \(items.map { $0.count }.reduce(0) { $0 + $1 })")
            if items.contains(where: { $0 == "Cherry" }) {
                Text("Has cherry")
            }
        }
        .padding()
    }
}
