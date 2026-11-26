import SwiftUI

struct Letter: Identifiable {
    let id: Character
}

struct Word: Identifiable {
    let id: Substring
}

struct ContentView: View {
    @State private var shown: Letter? = nil
    @State private var word: Word? = nil
    @State private var popped: Letter? = nil

    var body: some View {
        VStack {
            Button("Show") { shown = Letter(id: "a") }
                .sheet(item: $shown) { letter in
                    Text(String(letter.id))
                }
            Button("Word") { word = Word(id: "one two".prefix(3)) }
                .sheet(item: $word) { word in
                    Text(word.id)
                }
            Button("Pop") { popped = Letter(id: "e\u{301}") }
                .popover(item: $popped) { letter in
                    Text(String(letter.id))
                }
        }
        .padding()
    }
}
