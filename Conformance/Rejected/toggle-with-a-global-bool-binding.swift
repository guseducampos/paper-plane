import SwiftUI

let enabled = true

struct ContentView: View {
    var body: some View {
        Toggle("Global", isOn: $enabled)
    }
}
