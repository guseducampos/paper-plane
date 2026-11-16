import SwiftUI

struct ContentView: View {
    @State private var count = 0
    @State private var doubled = 0
    @State private var log: [String] = []

    var body: some View {
        VStack(spacing: 8) {
            Text("Count \(count), doubled \(doubled)")
            Text(log.joined(separator: " "))
            Button("Add") { count += 1 }
            Button("Same") { count = count }
        }
        .padding()
        .onChange(of: count) { oldValue, newValue in
            doubled = newValue * 2
            log.append("\(oldValue)->\(newValue)")
            print("count changed", oldValue, newValue)
        }
        .onChange(of: doubled) {
            print("doubled is now", doubled)
        }
    }
}
