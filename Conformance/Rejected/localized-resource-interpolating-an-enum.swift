import SwiftUI

enum Pick { case first }

struct ContentView: View {
    let stored: LocalizedStringResource = "Got \(Pick.first)"
    var body: some View {
        Text(stored).padding()
    }
}
