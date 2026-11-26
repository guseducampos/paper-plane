import SwiftUI

extension Color {
    func faded() -> Color { opacity(0.5) }
}

struct ContentView: View {
    var body: some View {
        Text("a").foregroundStyle(Color.red.faded())
    }
}
