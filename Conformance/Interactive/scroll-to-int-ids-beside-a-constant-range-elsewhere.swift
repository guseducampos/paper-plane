import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack {
            HStack { ForEach(0..<3) { _ in Image(systemName: "star.fill") } }
            ScrollViewReader { proxy in
                ScrollView {
                    ForEach(0..<20, id: \.self) { row in Text("Row \(row)").frame(height: 30) }
                }
                .frame(height: 100)
                Button("Row 5") { proxy.scrollTo(5, anchor: .top) }
            }
        }
        .frame(width: 200, height: 200)
    }
}
