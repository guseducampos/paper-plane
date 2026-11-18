import SwiftUI

struct ContentView: View {
    var body: some View {
        GeometryReader { proxy in
            Text("top \(proxy.safeAreaInsets.top)")
        }
    }
}
