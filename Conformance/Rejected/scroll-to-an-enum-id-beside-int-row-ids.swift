import SwiftUI

enum Marker: Hashable {
    case top
}

struct ContentView: View {
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                Text("Top").id(Marker.top)
                ForEach(0..<20, id: \.self) { row in Text("Row \(row)") }
            }
            Button("Top") { proxy.scrollTo(Marker.top) }
        }
    }
}
