import SwiftUI

struct Row: View {
    @Binding var value: Int
    init(value: Binding<Int>) { _value = value }

    var body: some View { Text("a") }
}

struct ContentView: View {
    var body: some View { Row(value: .constant(1)) }
}
