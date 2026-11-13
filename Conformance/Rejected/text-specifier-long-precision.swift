import SwiftUI

struct ContentView: View {
    let n = 7
    let x = 3.5
    var body: some View {
        Text("\(x, specifier: "%.100f")")
    }
}
