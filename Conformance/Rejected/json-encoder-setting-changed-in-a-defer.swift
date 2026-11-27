import SwiftUI

struct ContentView: View {
    @State private var encoder = JSONEncoder()

    var body: some View {
        Text(String(decoding: (try? encoder.encode(["path": "a/b"])) ?? Data(), as: UTF8.self))
            .task {
                let made = JSONEncoder()
                defer { made.outputFormatting = .withoutEscapingSlashes }
                encoder = made
                try? await Task.sleep(for: .milliseconds(20))
            }
    }
}
