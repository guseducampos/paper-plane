import SwiftUI

struct ContentView: View {
    let x = 3.5
    var body: some View {
        Text("\(x, specifier: "%.1f°")")
    }
}
