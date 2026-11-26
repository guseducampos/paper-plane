import SwiftUI

struct ContentView: View {
    let letters = Array("abcdefghijklmnopqrstuvwxyz")
    let words = "one two three four five six seven eight nine ten eleven twelve".split(separator: " ")

    var body: some View {
        ScrollViewReader { proxy in
            HStack {
                ScrollView {
                    VStack(spacing: 4) {
                        ForEach(letters, id: \.self) { letter in
                            Text(String(letter)).frame(height: 30)
                        }
                    }
                }
                ScrollView {
                    VStack(spacing: 4) {
                        ForEach(words, id: \.self) { word in
                            Text(word).frame(height: 30)
                        }
                    }
                }
            }
            .frame(height: 150)
            HStack {
                Button("Letter") { proxy.scrollTo(letters[18], anchor: .top) }
                Button("Word") { proxy.scrollTo(words[9], anchor: .top) }
                Button("First letter") { proxy.scrollTo(Character("a"), anchor: .top) }
                Button("First word") { proxy.scrollTo(words[0], anchor: .top) }
            }
        }
        .frame(width: 260, height: 220)
    }
}
