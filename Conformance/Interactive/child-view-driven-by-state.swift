import SwiftUI

struct Score: View {
    let value: Int

    var body: some View {
        if value > 1 {
            Text("High \(value)").bold()
        } else {
            Text("Low \(value)")
        }
    }
}

struct ContentView: View {
    @State private var value = 0

    var body: some View {
        VStack {
            Score(value: value)
            Button("Add") { value += 1 }
        }
    }
}
