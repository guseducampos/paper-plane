import SwiftUI

struct ContentView: View {
    let flag = true

    var label: some View {
        if flag {
            let title = "a"
            Text(title)
        } else {
            Text("b")
        }
    }

    var body: some View {
        label
    }
}
