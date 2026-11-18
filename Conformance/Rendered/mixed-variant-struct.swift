import SwiftUI

struct Card<Extra, Content: View>: View {
    let extra: Extra
    let content: Content

    var body: some View {
        content.padding()
    }
}

struct ContentView: View {
    var body: some View {
        Card(extra: 0, content: Text("Hello"))
    }
}
