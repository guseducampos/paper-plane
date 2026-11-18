import SwiftUI

struct ContentView: View {
    var body: some View {
        ScrollViewReader { proxy in
            let _ = proxy.scrollTo(5)
            ScrollView {
                ForEach(0..<20, id: \.self) { row in Text("Row \(row)") }
            }
        }
    }
}
