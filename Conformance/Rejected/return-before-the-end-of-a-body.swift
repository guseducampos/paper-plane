import SwiftUI

struct ContentView: View {
    let flag = true

    var body: some View {
        if flag {
            return Text("a")
        }
        return Text("b")
    }
}
