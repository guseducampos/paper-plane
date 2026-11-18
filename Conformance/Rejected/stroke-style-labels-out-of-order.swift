import SwiftUI

struct ContentView: View {

    var body: some View {
        Circle().stroke(style: StrokeStyle(dash: [2], lineWidth: 2))
    }
}
