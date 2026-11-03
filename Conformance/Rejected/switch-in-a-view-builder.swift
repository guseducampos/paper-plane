import SwiftUI

struct ContentView: View {
    let value = 1

    var body: some View {
        switch value {
        case 1: Text("One")
        default: Text("Other")
        }
    }
}
