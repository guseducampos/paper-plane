import SwiftUI

struct ContentView: View {
    let names: [String]? = ["a", "b"]

    var body: some View {
        VStack {
            if var list = names {
                let first = list.removeFirst()
                Text(first)
            }
        }
    }
}
