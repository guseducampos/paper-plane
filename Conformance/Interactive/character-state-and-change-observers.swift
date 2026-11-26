import SwiftUI

struct LetterPicker: View {
    @Binding var letter: Character

    var body: some View {
        Button("Next \(String(letter))") {
            letter = letter == "a" ? "b" : "a"
        }
    }
}

struct ContentView: View {
    @State private var letter: Character = "a"
    @State private var word: Substring = "ab".prefix(1)
    @State private var changes = 0

    var body: some View {
        VStack {
            LetterPicker(letter: $letter)
            Button("Grow \(String(word))") { word.append("x") }
            Text("Changes \(changes)")
        }
        .onChange(of: letter) { old, new in
            changes += 1
            print("letter", old, new)
        }
        .onChange(of: word) { old, new in
            changes += 1
            print("word", old, new)
        }
        .padding()
    }
}
