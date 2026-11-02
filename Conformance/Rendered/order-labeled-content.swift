import SwiftUI

func note(_ name: String) -> String {
    print(name)
    return name
}

struct ContentView: View {
    var body: some View {
        LabeledContent(content: { Text(note("content")) }, label: { Text(note("label")) })
    }
}
