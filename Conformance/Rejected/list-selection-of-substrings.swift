import SwiftUI

struct ContentView: View {
    @State private var chosen: Substring? = nil
    let words = "a b".split(separator: " ")

    var body: some View {
        List(words, id: \.self, selection: $chosen) { word in
            Text(word)
        }
    }
}
