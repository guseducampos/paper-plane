import SwiftUI

struct ContentView: View {
    let letter: Character = "a"

    var body: some View {
        Text("A")
            .task(id: letter) { }
    }
}
