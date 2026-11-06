import SwiftUI

let names = ["Ada", "Grace", "Alan"]

struct ContentView: View {
    @State private var picked = "none"

    var body: some View {
        VStack {
            Text("Picked \(picked)")
            ForEach(names, id: \.self) { name in
                Button(name) {
                    picked = name
                    print("picked", name)
                }
            }
        }
    }
}
