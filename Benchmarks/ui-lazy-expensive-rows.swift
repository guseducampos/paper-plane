import SwiftUI

func label(_ number: Int) -> String {
    var text = ""
    for part in 0..<15000 {
        text = "\(number) \(part) \(text.count)"
    }
    return text
}

struct ExpensiveRow: View {
    let number: Int

    var body: some View {
        Text("Row \(number): \(label(number))")
            .frame(height: 30)
    }
}

struct ContentView: View {
    @State private var counter = 0

    var body: some View {
        VStack(spacing: 0) {
            Button("Counter \(counter)") { counter += 1 }
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(0..<10000, id: \.self) { number in
                        ExpensiveRow(number: number)
                    }
                }
            }
        }
        .frame(width: 400, height: 520)
    }
}
