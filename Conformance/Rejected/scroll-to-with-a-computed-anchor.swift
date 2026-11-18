import SwiftUI

struct ContentView: View {
    let anchor = UnitPoint.bottom

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                ForEach(0..<20, id: \.self) { row in Text("Row \(row)") }
            }
            Button("Bottom") { proxy.scrollTo(19, anchor: anchor) }
        }
    }
}
