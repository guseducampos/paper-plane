import SwiftUI

struct ContentView: View {
    let flag = true
    let count = 3
    var body: some View {
        Text("a").foregroundStyle(flag ? .red : .ultraThinMaterial)
    }
}
