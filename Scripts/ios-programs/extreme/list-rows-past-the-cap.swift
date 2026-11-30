import SwiftUI

struct ContentView: View {
    @State private var target = 0

    var body: some View {
        ScrollViewReader { proxy in
            List(0..<10_001, id: \.self) { number in
                Text("Row \(number)")
            }
            .onAppear { proxy.scrollTo(10_000, anchor: .top) }
        }
    }
}
