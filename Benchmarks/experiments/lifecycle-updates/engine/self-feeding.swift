import SwiftUI

struct ContentView: View {
    @State private var count = 0
    @State private var flips = false
    @State private var ratio = Double.nan

    var body: some View {
        VStack {
            Text("count \(count)")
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
        .onChange(of: count) {
            print("count changed")
            count += 1
        }
        .onChange(of: ratio) { count += 1 }
        .onAppear { count += 1 }
    }
}
