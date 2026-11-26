import SwiftUI

struct ContentView: View {
    let flag = true
    var label: some View {
        if flag { Text("a") } else { Text("b") }
    }
    var body: some View {
        label
    }
}
