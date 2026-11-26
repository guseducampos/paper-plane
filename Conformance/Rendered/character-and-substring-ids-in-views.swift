import SwiftUI
import Charts

struct Word: Identifiable {
    let id: Substring
    let length: Int
}

struct ContentView: View {
    let letters = Array("abcab")
    let words = "red green blue".split(separator: " ").map { Word(id: $0, length: $0.count) }
    let mark: Substring = "mark".prefix(2)
    let initial: Character = "q"

    var body: some View {
        VStack {
            ForEach(words) { word in
                Text("\(word.id) \(word.length)")
            }
            Text("marked").id(mark)
            List(Array("xyz"), id: \.self) { letter in
                Text(String(letter))
            }
            .frame(height: 90)
            Chart {
                ForEach(Array(Set(letters)).sorted(), id: \.self) { letter in
                    BarMark(x: .value("Letter", String(letter)), y: .value("Count", letters.filter { $0 == letter }.count))
                }
            }
            .frame(width: 200, height: 100)
            Text(String(initial))
                .animation(.default, value: initial)
        }
        .padding()
    }
}
