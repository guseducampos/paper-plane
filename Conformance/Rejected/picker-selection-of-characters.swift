import SwiftUI

struct ContentView: View {
    @State private var letter: Character = "a"

    var body: some View {
        Picker("Letter", selection: $letter) {
            Text("A").tag(Character("a"))
            Text("B").tag(Character("b"))
        }
    }
}
