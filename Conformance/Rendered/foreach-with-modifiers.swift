import SwiftUI

let names = ["Ada", "Grace", "Alan"]

struct ContentView: View {
    var body: some View {
        VStack {
            ForEach(names, id: \.self) { name in
                Text(name)
            }
            .padding(6)
            .opacity(0.5)
        }
    }
}
