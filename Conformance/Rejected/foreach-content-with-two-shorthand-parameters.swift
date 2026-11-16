import SwiftUI

struct ContentView: View {
    let names = ["Ada", "Grace"]

    var body: some View {
        VStack {
            ForEach(names, id: \.self) {
                Text("\($0) \($1)")
            }
        }
    }
}
