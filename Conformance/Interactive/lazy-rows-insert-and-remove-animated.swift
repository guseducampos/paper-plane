import SwiftUI

struct ContentView: View {
    @State private var numbers = Array(0..<5)
    @State private var next = 1000

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button("Insert") {
                    withAnimation(.linear(duration: 2)) {
                        numbers.append(next)
                        next += 1
                    }
                }
                Button("Remove") {
                    withAnimation(.linear(duration: 2)) {
                        numbers.removeLast()
                    }
                }
            }
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(numbers, id: \.self) { number in
                        Text("Row \(number)")
                            .frame(maxWidth: .infinity, minHeight: 30)
                            .background(number % 2 == 0 ? Color.yellow : Color.mint)
                            .transition(.opacity)
                    }
                }
            }
        }
        .frame(width: 300, height: 240)
    }
}
