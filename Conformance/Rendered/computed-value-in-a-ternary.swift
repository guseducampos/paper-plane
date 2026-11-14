import SwiftUI

struct ContentView: View {
    let flag = true
    var body: some View {
        Text("a").foregroundStyle(flag ? Color.red.opacity(0.5) : .blue)
    }
}
