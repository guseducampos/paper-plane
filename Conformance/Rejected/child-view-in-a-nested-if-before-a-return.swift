import SwiftUI

struct Child: View {
    var body: some View {
        Text("child").onAppear { print("appear") }
    }
}

struct ContentView: View {
    let flag = true

    var body: some View {
        if flag {
            Child()
        }
        return Text("b")
    }
}
