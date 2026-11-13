import SwiftUI

struct ContentView: View {
    let n = 7
    let x = 3.5
    var body: some View {
        Text("\(n, specifier: "%d\u{600}%s")")
    }
}
