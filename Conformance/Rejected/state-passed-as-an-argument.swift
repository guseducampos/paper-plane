import SwiftUI

struct Row: View {
    @State var count = 0

    var body: some View {
        Text("\(count)")
    }
}

struct ContentView: View {
    var body: some View {
        Row(count: 3)
    }
}
