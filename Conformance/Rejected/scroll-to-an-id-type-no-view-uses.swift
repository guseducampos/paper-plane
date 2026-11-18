import SwiftUI

struct ContentView: View {
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                ForEach(0..<20, id: \.self) { row in Text("Row \(row)") }
            }
            Button("Top") { proxy.scrollTo("first") }
        }
    }
}
