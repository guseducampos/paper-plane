import SwiftUI

struct ContentView: View {
    var body: some View {
        Text("a").tint(LinearGradient(colors: [.red, .blue], startPoint: .top, endPoint: .bottom))
    }
}
