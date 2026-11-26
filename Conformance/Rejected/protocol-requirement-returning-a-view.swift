import SwiftUI

protocol Card {
    var title: String { get }
    func makeView() -> some View
}

struct ContentView: View {
    var body: some View {
        Text("a")
    }
}
