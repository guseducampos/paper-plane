import SwiftUI

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                ForEach(0..<20, id: \.self) { row in Text("Row \(row)") }
            }
            Button("Count \(count)") {
                count = proxy.$sequence + 1
            }
        }
    }
}
