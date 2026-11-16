import SwiftUI

struct ContentView: View {
    let name = "Swift Playgrounds"
    let words = "one two three".split(separator: " ")

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(name.prefix(5))
            Text(name.dropFirst(6))
            Label(name.prefix(3), systemImage: "star")
            Button(name.suffix(6)) {}
            ForEach(words.indices, id: \.self) { index in
                Text(words[index])
            }
            Text(12_345.formatted(.number.notation(.compactName)))
            Text(1_500, format: .number.notation(.compactName))
        }
        .padding()
    }
}
