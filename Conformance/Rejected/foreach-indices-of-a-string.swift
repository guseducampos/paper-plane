import SwiftUI

let word = "abc"

struct ContentView: View {
    var body: some View {
        VStack {
            ForEach(word.indices, id: \.self) { index in
                Text("x")
            }
        }
    }
}
