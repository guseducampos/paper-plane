import SwiftUI

struct ContentView: View {
    let count: Int? = 3
    var stored: LocalizedStringResource { "Got \(count)" }
    var body: some View {
        Text(stored).padding()
    }
}
