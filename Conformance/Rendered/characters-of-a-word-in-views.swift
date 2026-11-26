import SwiftUI

struct LetterCount: Identifiable {
    let id: Character
    let count: Int
}

struct ContentView: View {
    let word = "Swïfte\u{301}"
    let vowels: Set<Character> = ["a", "e", "i", "ï", "o", "u"]
    let counts = [LetterCount(id: "s", count: 3), LetterCount(id: "e\u{301}", count: 1)]
    let mark: Character = "m"

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 4) {
                ForEach(Array(word), id: \.self) { letter in
                    Text(String(letter))
                        .foregroundStyle(vowels.contains(letter) ? .red : .primary)
                }
            }
            Text(word.filter { $0.isLetter }.uppercased())
            Text(String(word.reversed()))
            Text("\(word.count) characters, \(word.filter { vowels.contains($0) }.count) vowels")
            Text(word.split(separator: "f").map(String.init).joined(separator: " | "))
            ForEach(Array("e\u{301}x".enumerated()), id: \.offset) { pair in
                Text("\(pair.offset): \(pair.element)")
            }
            ForEach(counts) { entry in
                Text("\(entry.id) × \(entry.count)")
            }
            Text("marked").id(mark)
            HStack {
                ForEach("one two three".split(separator: " "), id: \.self) { part in
                    Text(part)
                }
            }
        }
        .padding()
    }
}
