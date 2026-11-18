import SwiftUI

func count<T>(_ items: [T]) -> Int { items.count }

struct Card<Content: View>: View {
    let content: Content
    var body: some View {
        Text("\(count([content]))")
    }
}

struct ContentView: View {
    var body: some View { Card(content: Text("a")) }
}
