import SwiftUI

struct ContentView: View {
    let mode = 1

    var label: some View {
        switch mode {
        case 1: Text("one")
        default: Image(systemName: "star")
        }
    }

    var body: some View {
        label
    }
}
