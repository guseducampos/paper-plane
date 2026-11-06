import SwiftUI

let names = ["Ada", "Grace"]

struct ContentView: View {
    var body: some View {
        VStack {
            ForEach(names) { name in
                Text(name)
            }
        }
    }
}
