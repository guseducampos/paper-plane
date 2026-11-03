import SwiftUI

struct Stepper2: View {
    @Binding var value: Int

    var body: some View {
        Button("Add") { value += 1 }
    }
}

struct ContentView: View {
    @State private var total = 5

    var body: some View {
        VStack {
            Text("Total \(total)")
            Stepper2(value: $total)
        }
    }
}
