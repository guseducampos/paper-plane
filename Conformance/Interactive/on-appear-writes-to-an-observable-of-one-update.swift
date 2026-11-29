import SwiftUI

@Observable
final class Counter {
    var count = 0
}

struct ContentView: View {
    @State private var shows = false
    @State private var counter = Counter()

    var body: some View {
        VStack(spacing: 0) {
            Button("Show") {
                print("action")
                shows = true
            }
            Text("count \(counter.count)")
            if shows {
                ForEach(0..<17, id: \.self) { index in
                    Text("row \(index)")
                        .frame(height: 20)
                        .onAppear {
                            print("appear \(index) sees \(counter.count)")
                            counter.count += 1
                        }
                }
            }
        }
        .onChange(of: counter.count) { old, new in print("onChange count \(old)->\(new)") }
        .frame(width: 400, height: 520, alignment: .top)
    }
}
