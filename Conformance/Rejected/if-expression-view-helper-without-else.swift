import SwiftUI

struct ContentView: View {
    let flag = true

    var label: some View {
        if flag { Text("a") }
    }

    var body: some View {
        label
    }
}
