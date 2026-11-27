import SwiftUI

struct ContentView: View {
    var body: some View {
        GeometryReader { geo in
            Text(geo.size.width.formatted(.number.precision(.fractionLength(1))))
        }
    }
}
