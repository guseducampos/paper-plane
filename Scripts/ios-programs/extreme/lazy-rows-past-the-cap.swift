import SwiftUI

struct ContentView: View {
    var body: some View {
        ScrollView {
            LazyVStack {
                ForEach(0..<100_001, id: \.self) { number in
                    Text("Row \(number)")
                }
            }
        }
    }
}
