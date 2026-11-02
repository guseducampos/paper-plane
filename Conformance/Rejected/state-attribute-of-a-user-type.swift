import SwiftUI

struct State {}

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        Text("\(count)")
    }
}
