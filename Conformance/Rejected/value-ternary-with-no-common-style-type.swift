import SwiftUI

struct ContentView: View {
    let flag = true
    let other = false
    var body: some View {
        Text("a").foregroundStyle(flag ? .secondary : other ? .blue : .tertiary)
    }
}
