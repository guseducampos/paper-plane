import SwiftUI

struct ContentView: View {
    let palette: [Color] = [.red, .blue]

    var body: some View {
        HStack {
            ForEach(palette, id: \.self) { color in
                Circle().fill(color)
            }
        }
    }
}
