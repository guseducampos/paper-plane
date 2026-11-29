import SwiftUI

struct ContentView: View {
    @State private var shows = false
    @State private var level = 0

    var body: some View {
        VStack(spacing: 0) {
            Button("Show") {
                print("action")
                shows = true
            }
            Text("level \(level)")
            if shows {
                ForEach(0..<min(level + 1, 30), id: \.self) { depth in
                    Text("\(depth)")
                        .frame(width: 8, height: 4)
                        .onAppear {
                            print("appear \(depth) sees level=\(level)")
                            level = max(level, depth + 1)
                        }
                }
            }
        }
        .onChange(of: level) { old, new in print("onChange level \(old)->\(new)") }
        .frame(width: 400, height: 520, alignment: .top)
    }
}
