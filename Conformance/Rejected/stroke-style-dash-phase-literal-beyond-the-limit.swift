import SwiftUI

struct ContentView: View {

    var body: some View {
        Circle().stroke(.red, style: StrokeStyle(dash: [2], dashPhase: -1e10))
    }
}
