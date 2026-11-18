import SwiftUI

struct ContentView: View {
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                ForEach(0..<20, id: \.self) { row in
                    Text("Row \(row)").frame(height: 30)
                }
            }
            .frame(height: 100)
            HStack {
                Button("Text") { proxy.scrollTo("10", anchor: .top) }
                Button("Number") { proxy.scrollTo(10, anchor: .top) }
            }
        }
        .frame(width: 200, height: 160)
    }
}
