import SwiftUI

enum Section: Hashable {
    case first, second
}

enum Anchor: Hashable {
    case start, end
}

struct ContentView: View {
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    Text("Second section").frame(height: 30).id(Section.second)
                    ForEach(0..<12, id: \.self) { row in Text("Row \(row)").frame(height: 30) }
                    Text("End anchor").frame(height: 30).id(Anchor.end)
                    ForEach(12..<24, id: \.self) { row in Text("Row \(row)").frame(height: 30) }
                }
            }
            .frame(height: 100)
            HStack {
                Button("End") { proxy.scrollTo(Anchor.end, anchor: .top) }
                Button("Second") { proxy.scrollTo(Section.second, anchor: .top) }
            }
        }
        .frame(width: 200, height: 160)
    }
}
