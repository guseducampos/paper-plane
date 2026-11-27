import SwiftUI

struct ContentView: View {
    @State private var ticks = 0
    @State private var cancellable: AnyCancellable?

    var body: some View {
        Text("\(ticks)")
    }
}
