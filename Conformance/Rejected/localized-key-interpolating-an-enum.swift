import SwiftUI

enum Pick { case first }

struct ContentView: View {
    let stored: LocalizedStringKey = "Got \(Pick.first)"
    var body: some View {
        Text(stored).padding()
    }
}
