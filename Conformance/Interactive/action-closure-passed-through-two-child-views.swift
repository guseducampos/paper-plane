import SwiftUI

struct CountButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: "star")
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct Row: View {
    let count: Int
    let onTap: () -> Void

    var body: some View {
        HStack {
            Text("Count \(count)")
            CountButton(title: "Tap", action: onTap)
        }
    }
}

struct ContentView: View {
    @State private var counts = [0, 0]

    var body: some View {
        VStack {
            ForEach(0..<2, id: \.self) { index in
                Row(count: counts[index], onTap: { increment(index) })
            }
        }
        .padding()
    }

    func increment(_ index: Int) {
        counts[index] += 1
        print("tapped", index, counts[index])
    }
}
