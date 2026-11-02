import SwiftUI
func seed() -> Int { 1 }

struct ContentView: View {
    @State private var seed = 0
    @State private var value = seed()

    var body: some View { Text("\(value)") }
}
