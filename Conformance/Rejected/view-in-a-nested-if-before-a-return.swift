import SwiftUI

struct ContentView: View {
    let flag = true

    var body: some View {
        if flag {
            Text("a")
        }
        return Text("b")
    }
}
