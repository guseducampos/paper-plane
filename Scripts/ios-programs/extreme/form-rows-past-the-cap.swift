import SwiftUI

struct ContentView: View {
    var body: some View {
        Form {
            Section("Rows") {
                ForEach(0..<10_001, id: \.self) { number in
                    Text("Row \(number)")
                }
            }
        }
    }
}
