import SwiftUI

struct ContentView: View {
    let flag = true

    var label: some View {
        if flag { Text("a") } else { Image(systemName: "star") }
    }

    var body: some View {
        label
    }
}
