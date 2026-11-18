import SwiftUI

struct ContentView: View {
    var body: some View {
        ScrollViewReader { proxy in
            let target = { () -> Int in proxy.scrollTo(5); return 5 }()
            ScrollView {
                ForEach(0..<20, id: \.self) { row in Text("Row \(row) of \(target)") }
            }
        }
    }
}
