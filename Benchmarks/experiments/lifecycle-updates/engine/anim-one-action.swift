import SwiftUI

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        VStack(spacing: 0) {
            Button("Write six times") {
                print("action")
                for index in 0..<6 {
                    if index % 2 == 0 {
                        withAnimation(.linear(duration: 0.2)) { count += 1 }
                    } else {
                        count += 1
                    }
                }
            }
            Text("count \(count)")
        }
        .onChange(of: count) { old, new in print("onChange count \(old)->\(new)") }
        .frame(width: 400, height: 520, alignment: .top)
    }
}
