import SwiftUI

struct ContentView: View {
    let value = 2

    var body: some View {
        switch value {
        case 1:
            let label = "One"
            Text(label)
        default:
            Text("Other")
        }
    }
}
