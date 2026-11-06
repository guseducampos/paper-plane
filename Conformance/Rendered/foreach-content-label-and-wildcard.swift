import SwiftUI

let names = ["Ada", "Grace"]

struct ContentView: View {
    var body: some View {
        VStack {
            ForEach(0..<2, content: { _ in
                Text("Same")
            })
            ForEach(names, id: \.self, content: { name in
                Text(name)
            })
        }
    }
}
