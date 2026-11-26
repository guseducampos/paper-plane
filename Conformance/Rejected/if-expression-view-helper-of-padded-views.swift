import SwiftUI

struct ContentView: View {
    let flag = true

    var label: some View {
        if flag { Text("a").padding() } else { Text("b").padding() }
    }

    var body: some View {
        label
    }
}
