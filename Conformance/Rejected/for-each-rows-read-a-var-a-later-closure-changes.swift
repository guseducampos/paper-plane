import SwiftUI
struct ContentView: View {
    var body: some View {
        var offset = 0
        return VStack(spacing: 0) {
            ForEach(0..<2, id: \.self) { number in
                Text("Row \(number) offset \(offset)")
            }
            let added = [4, 5].map { value in
                offset += value
                return offset
            }
            Text("Added \(added.count)")
        }
    }
}
