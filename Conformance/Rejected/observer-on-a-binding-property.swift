import SwiftUI

struct Child: View {
    @Binding var value: Int {
        didSet { print(value) }
    }

    var body: some View {
        Text("\(value)")
    }
}

struct ContentView: View {
    @State private var value = 0

    var body: some View {
        Child(value: $value)
    }
}
