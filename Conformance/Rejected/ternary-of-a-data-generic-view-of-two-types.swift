import SwiftUI

struct Box<T>: View {
    let value: T
    var body: some View { Text("box") }
}

struct ContentView: View {
    let flag = true

    var body: some View {
        VStack {
            flag ? Box(value: 1) : Box(value: "a")
        }
    }
}
