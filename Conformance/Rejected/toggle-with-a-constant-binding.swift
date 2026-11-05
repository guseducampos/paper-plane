import SwiftUI

struct ContentView: View {
    var body: some View {
        Toggle("Always", isOn: .constant(true))
    }
}
