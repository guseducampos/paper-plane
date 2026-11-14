import SwiftUI

struct ContentView: View {
    let fruits = ["Apple", "Pear", "Plum"]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array(fruits.enumerated()), id: \.offset) { index, fruit in
                HStack {
                    Text("\(index + 1).")
                        .foregroundStyle(.secondary)
                    Text(fruit)
                        .fontWeight(index == 0 ? .bold : .regular)
                }
            }
            ForEach(fruits.enumerated(), id: \.element) { pair in
                Text("\(pair.element) at \(pair.offset)")
                    .font(.caption)
            }
        }
        .padding()
        .frame(width: 200)
    }
}
