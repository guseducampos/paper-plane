import SwiftUI

struct ContentView: View {
    let n = 7
    var body: some View {
        Text("\(n, specifier: "items")")
    }
}
