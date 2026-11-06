import SwiftUI

let names = ["Ada"]

struct ContentView: View {
    var body: some View {
        VStack {
            ForEach(names, id: \.self) { name in
                Text(name)
            } extra: {
                Text("x")
            }
        }
    }
}
