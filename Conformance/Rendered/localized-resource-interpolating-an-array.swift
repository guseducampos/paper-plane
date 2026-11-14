import SwiftUI

struct ContentView: View {
    let numbers = [1, 2]
    var stored: LocalizedStringResource { "Got \(numbers)" }
    var body: some View {
        Text(stored).padding()
    }
}
