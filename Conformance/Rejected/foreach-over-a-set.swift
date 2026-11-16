import SwiftUI

struct ContentView: View {
    let tags: Set<String> = ["a", "b"]
    var body: some View {
        VStack {
            ForEach(tags, id: \.self) { tag in
                Text(tag)
            }
        }
    }
}
