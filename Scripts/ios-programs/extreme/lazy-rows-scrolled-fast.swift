import SwiftUI

struct Row: View {
    let number: Int
    @State private var isOn = false

    var body: some View {
        Toggle("Row \(number)", isOn: $isOn)
    }
}

struct ContentView: View {
    @State private var target = 0

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack {
                    ForEach(0..<100_000, id: \.self) { number in
                        Row(number: number)
                    }
                }
            }
            .onChange(of: target) {
                proxy.scrollTo(target, anchor: .top)
            }
            .task {
                for step in 0..<200 where !Task.isCancelled {
                    target = (step * 7_919) % 100_000
                    try? await Task.sleep(for: .milliseconds(5))
                }
            }
        }
    }
}
