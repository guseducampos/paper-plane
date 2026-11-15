import SwiftUI

struct ContentView: View {
    var body: some View {
        RadialGradient(colors: [.red, .blue], center: .center, startRadius: 0, endRadius: 2e9)
    }
}
