import SwiftUI

struct ContentView: View {
    let style = StrokeStyle(lineWidth: 2)
    var body: some View {
        Circle().stroke(style: style)
    }
}
