import SwiftUI

struct ContentView: View {
    @State private var taps = 0

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                ForEach(0..<20) { row in
                    Text("Row \(row)")
                        .frame(maxWidth: .infinity)
                        .frame(height: 30)
                        .background(row % 2 == 0 ? Color.yellow : Color.mint)
                }
            }
            .frame(height: 100)
            Button("Row 5, tapped \(taps)") {
                taps += 1
                proxy.scrollTo(5, anchor: .top)
            }
        }
        .frame(width: 200, height: 160)
    }
}
