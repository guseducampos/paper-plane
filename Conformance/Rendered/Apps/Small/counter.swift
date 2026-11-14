import SwiftUI

struct ContentView: View {
    @State private var count = 3

    var body: some View {
        VStack(spacing: 16) {
            Text("\(count)")
                .font(.system(size: 48, weight: .bold))
                .foregroundStyle(count > 0 ? .green : .red)
            HStack(spacing: 12) {
                Button("-") { count -= 1 }
                Button("Reset") { count = 0 }
                Button("+") { count += 1 }
            }
            .buttonStyle(.bordered)
        }
        .padding()
        .frame(width: 240)
    }
}
