import SwiftUI

func weight(_ n: Int) -> Int {
    var total = 0
    for k in 0..<20_000 { total = (total + k * (n + 1)) % 1_000_003 }
    return total
}

struct ContentView: View {
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(0..<300, id: \.self) { n in
                    Text("Row \(n): \(weight(n))")
                        .frame(height: 30)
                }
            }
        }
        .frame(width: 300, height: 200)
    }
}
