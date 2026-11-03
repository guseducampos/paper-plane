import SwiftUI

struct Row: View {
    @Binding var value: Int
    var body: some View { Text("\(value)") }
}

struct ContentView: View {
    var body: some View { Row(value: .constant(1)) }
}
