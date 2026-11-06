import SwiftUI

let word = "abc"

struct ContentView: View {
    var body: some View {
        VStack {
            ForEach(word, id: \.self) { letter in
                Text(String(letter))
            }
        }
    }
}
