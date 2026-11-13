import SwiftUI

struct ContentView: View {
    let n = 7
    var body: some View {
        VStack {
            Text("\u{600}%@ \(n)")
            Text("\u{600}%\(n, specifier: "d%d")")
        }
    }
}
