import SwiftUI
func padding() -> Int { 1 }

struct ContentView: View {
    @State private var value = padding()

    var body: some View { Text("\(value)") }
}
