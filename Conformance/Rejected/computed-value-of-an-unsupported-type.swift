import SwiftUI

struct ContentView: View {
    var body: some View {
        Text("a").animation(.easeInOut(duration: 1), value: 1)
    }
}
