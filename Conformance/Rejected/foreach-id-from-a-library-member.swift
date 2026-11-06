import SwiftUI

let names = ["a", "bb"]

struct ContentView: View {
    var body: some View {
        VStack {
            ForEach(names, id: \.count) { name in
                Text(name)
            }
        }
    }
}
