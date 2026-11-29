import SwiftUI

func bump(_ text: inout String) -> String {
    text += "b"
    return text
}

struct ContentView: View {
    @State private var flag = true

    var body: some View {
        var title = "a"
        return VStack {
            if flag {
                ForEach(0..<2, id: \.self) { _ in Text(title) }
            } else {
                let added = bump(&title)
                Text(added)
            }
        }
    }
}
