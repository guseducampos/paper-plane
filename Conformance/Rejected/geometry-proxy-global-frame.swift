import SwiftUI

struct ContentView: View {
    var body: some View {
        GeometryReader { proxy in
            Text("x \(proxy.frame(in: .global).minX)")
        }
    }
}
