import SwiftUI

struct ContentView: View {
    @State private var shown = false
    @State private var count = 0

    var body: some View {
        VStack {
            if shown {
                Text("Shown \(count)")
                    .onAppear { print("appeared", count) }
                    .onDisappear { print("disappeared", count) }
                    .task { print("task started", count) }
            }
            Button("Insert then remove") {
                withAnimation(.linear(duration: 0.2)) { shown = true }
                count += 1
                shown = false
            }
            Text("count \(count)")
        }
        .padding()
    }
}
