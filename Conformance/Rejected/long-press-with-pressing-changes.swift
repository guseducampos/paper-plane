import SwiftUI

struct ContentView: View {
    @State private var pressing = false

    var body: some View {
        Text(pressing ? "Down" : "Up")
            .onLongPressGesture(minimumDuration: 1, perform: {}, onPressingChanged: { down in pressing = down })
    }
}
