import SwiftUI

struct ContentView: View {
    let tint: Color? = .red

    var body: some View {
        Text("A").foregroundColor(tint)
    }
}
