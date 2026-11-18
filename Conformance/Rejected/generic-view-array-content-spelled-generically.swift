import SwiftUI

struct Stack2<Content: View>: View {
    let items: Array<Content>

    var body: some View { Text("\(items.count)") }
}

struct ContentView: View {
    var body: some View { Stack2(items: [Text("a"), Text("b")]) }
}
