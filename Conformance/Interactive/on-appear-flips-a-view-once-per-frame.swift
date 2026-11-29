import SwiftUI

struct ContentView: View {
    @State private var flips = false
    @State private var shown = false

    var body: some View {
        VStack {
            Button("Show") { shown = true }
            if shown {
                if flips {
                    Text("a").onAppear {
                        print("a appears")
                        flips = false
                    }
                } else {
                    Text("b").onAppear {
                        print("b appears")
                        flips = true
                    }
                }
            }
        }
        .frame(width: 200, height: 100)
    }
}
