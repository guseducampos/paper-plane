import SwiftUI

struct ContentView: View {
    @State private var on = true

    var body: some View {
        Button("S") { }.buttonStyle(BorderedButtonStyle.bordered)
    }
}
