import SwiftUI

enum Marker: Hashable {
    case bottom
}

struct ContentView: View {
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                ForEach(0..<20, id: \.self) { row in
                    Text("Row \(row)").frame(height: 30)
                }
                Text("Bottom").id(Marker.bottom)
            }
            .frame(height: 100)
            Button("Bottom") { proxy.scrollTo(Marker.bottom, anchor: .top) }
        }
        .frame(width: 200, height: 160)
    }
}
