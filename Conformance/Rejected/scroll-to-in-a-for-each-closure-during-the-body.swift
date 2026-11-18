import SwiftUI

struct ContentView: View {
    var body: some View {
        ScrollViewReader { proxy in
            let wanted: [Int] = [5]
            let targets = wanted.map { row -> Int in proxy.scrollTo(row); return row }
            ScrollView {
                ForEach(0..<20, id: \.self) { row in Text("Row \(row) of \(targets.count)") }
            }
        }
    }
}
