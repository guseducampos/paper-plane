import SwiftUI

struct ContentView: View {
    var body: some View {
        Toggle("On", isOn: Binding.constant(true))
    }
}
