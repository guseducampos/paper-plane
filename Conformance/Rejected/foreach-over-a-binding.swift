import SwiftUI

struct ContentView: View {
    @State private var names = ["Ada", "Grace"]

    var body: some View {
        VStack {
            ForEach($names, id: \.self) { $name in
                TextField("Name", text: $name)
            }
        }
    }
}
