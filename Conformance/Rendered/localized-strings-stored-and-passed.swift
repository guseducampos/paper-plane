import SwiftUI

struct Choice: Identifiable {
    let id: Int
    let text: LocalizedStringResource
}

struct Row: View {
    let title: LocalizedStringResource
    let caption: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading) {
            Text(title).font(.headline)
            Text(caption).font(.caption)
        }
    }
}

struct ContentView: View {
    let choices = [Choice(id: 1, text: "Venus"), Choice(id: 2, text: "Mars **bold**")]
    let missing: [Choice] = []
    let count = 3
    let isLast = true
    @State private var isOn = true
    let flagged: LocalizedStringResource = "Flag \(true) and \(2.5)"

    var nextTitle: LocalizedStringKey {
        isLast ? "See Results" : "Next"
    }

    var fallback: LocalizedStringResource {
        missing.first?.text ?? "Nothing here"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(choices) { choice in
                Text(choice.text)
            }
            Row(title: "Question \(count)", caption: "Score: **\(count)** of 4")
            Text(fallback)
            Button(nextTitle) {}
            Label(choices[0].text, systemImage: "star")
            Toggle(choices[1].text, isOn: $isOn)
            Text(flagged)
        }
        .padding()
        .frame(width: 260)
    }
}
