import SwiftUI

struct ContentView: View {
    @State private var color = Color.red

    var body: some View {
        ColorPicker("Color", selection: $color)
    }
}
