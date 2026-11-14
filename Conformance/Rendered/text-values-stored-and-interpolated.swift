import SwiftUI

struct FeedbackBar: View {
    let isCorrect: Bool
    let answer: LocalizedStringResource

    private var message: Text {
        isCorrect ? Text("Correct!") : Text("Not quite. The answer is \(Text(answer).bold()).")
    }

    var body: some View {
        Label {
            message
        } icon: {
            Image(systemName: isCorrect ? "checkmark.seal.fill" : "xmark.seal.fill")
                .foregroundStyle(isCorrect ? .green : .red)
        }
    }
}

func caption(_ value: Int) -> Text {
    Text("Value \(value)").italic()
}

struct ContentView: View {
    let title: Text = Text("Stored").bold()

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            FeedbackBar(isCorrect: true, answer: "Mars")
            FeedbackBar(isCorrect: false, answer: "Pacific")
            title
            title.foregroundStyle(.blue)
            caption(4)
            Text("Mixed \(Text("bold").bold()) and \(caption(2))")
        }
        .padding()
        .frame(width: 320)
    }
}
