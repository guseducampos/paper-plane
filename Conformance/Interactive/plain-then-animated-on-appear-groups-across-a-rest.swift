import SwiftUI

struct ContentView: View {
    @State private var shows = false
    @State private var count = 0

    var body: some View {
        VStack(spacing: 0) {
            Button("Show") { shows = true }
            Text("count \(count)")
            if shows {
                ForEach(0..<6, id: \.self) { index in
                    Text("row \(index)").frame(height: 20)
                        .onAppear {
                            print("appear \(index) busy \(busy(index))")
                            if index < 3 { withAnimation(.linear(duration: 0.2)) { count += 1 } } else { count += 1 }
                        }
                }
            }
        }
        .onChange(of: count) { old, new in print("onChange count \(old)->\(new)") }
        .frame(width: 400, height: 520, alignment: .top)
    }

    private func busy(_ seed: Int) -> Int {
        var sum = seed
        for index in 0..<400_000 {
            sum = (sum + index) % 1_000_003
        }
        return sum % 10
    }
}
