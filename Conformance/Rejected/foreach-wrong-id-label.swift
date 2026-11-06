import SwiftUI

let names = ["Ada"]

struct ContentView: View {
    var body: some View {
        VStack {
            ForEach(names, key: \.self) { name in
                Text(name)
            }
        }
    }
}
