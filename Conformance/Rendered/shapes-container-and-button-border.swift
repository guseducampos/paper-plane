import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 8) {
            Text("border").padding().background(.red, in: .buttonBorder)
            VStack { Text("container").padding().background(.blue, in: .containerRelative) }
                .containerShape(.capsule)
            Text("rect").padding().containerShape(.rect(cornerRadius: 8))
        }
        .padding()
    }
}
