import SwiftUI

struct ContentView: View {

    var body: some View {
        Circle().stroke(style: StrokeStyle(lineWidth: 2, dash: [1e10]))
    }
}
