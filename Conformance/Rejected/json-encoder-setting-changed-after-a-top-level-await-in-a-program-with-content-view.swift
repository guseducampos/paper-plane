import SwiftUI

let encoder = JSONEncoder()
try? await Task.sleep(for: .milliseconds(1))
encoder.outputFormatting = .prettyPrinted

struct ContentView: View {
    var body: some View {
        Text(String(decoding: (try? encoder.encode([1])) ?? Data(), as: UTF8.self))
    }
}
