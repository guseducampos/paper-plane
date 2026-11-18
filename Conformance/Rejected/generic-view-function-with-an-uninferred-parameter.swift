import SwiftUI

struct ContentView: View {
    var body: some View {
        pair { Text("a") }
    }

    func pair<First: View, Second: View>(@ViewBuilder _ first: () -> First) -> some View {
        first()
    }
}
