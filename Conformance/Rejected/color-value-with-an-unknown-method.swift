import SwiftUI

struct ContentView: View {
    let tint: Color = .blue

    var body: some View {
        Text("A").foregroundStyle(tint.lighter(by: 2))
    }
}
