import SwiftUI

let names = ["Ada", "Grace"]

struct ContentView: View {
    var body: some View {
        VStack {
            ForEach(names, id: \.self) {
                Text($0)
                HStack {
                    Text($0.uppercased())
                }
            }
        }
    }
}
