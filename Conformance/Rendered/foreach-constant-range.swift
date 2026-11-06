import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack {
            ForEach(0..<3) { index in
                Text("Row \(index)")
            }
            Text("End")
        }
    }
}
