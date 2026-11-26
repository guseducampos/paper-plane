import SwiftUI

struct Tag: View {
    let name: String
    var body: some View { Text(name) }
    func padding() -> some View { Text("custom \(name)") }
}

struct ContentView: View {
    let flag = true
    var body: some View {
        VStack {
            (flag ? Tag(name: "a") : Tag(name: "b")).padding()
        }
    }
}
