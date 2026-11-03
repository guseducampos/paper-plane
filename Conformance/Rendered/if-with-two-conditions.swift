import SwiftUI

struct ContentView: View {
    let a = true
    let b = false

    var body: some View {
        VStack {
            if a, !b {
                Text("Both")
            }
        }
    }
}
