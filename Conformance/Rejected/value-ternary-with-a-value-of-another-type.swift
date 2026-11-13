import SwiftUI

struct ContentView: View {
    let flag = false
    var body: some View {
        Text("a").foregroundStyle(flag ? .red : Text.Scale.secondary)
    }
}
