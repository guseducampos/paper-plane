import SwiftUI

struct Maybe: View {
    let show: Bool

    var body: some View {
        if show {
            Text("Shown")
        }
    }
}

struct ContentView: View {
    var body: some View {
        VStack {
            Maybe(show: true).padding(10)
            Maybe(show: false).padding(10)
        }
    }
}
