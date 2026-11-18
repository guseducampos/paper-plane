import SwiftUI

struct ContentView: View {
    let cap = CGLineCap.round
    var body: some View {
        Circle().stroke(style: StrokeStyle(lineWidth: 2, lineCap: cap))
    }
}
