import SwiftUI

struct ContentView: View {
    @State private var views = 1200.0
    var body: some View {
        TextField("Views", value: $views, format: .number.notation(.compactName))
    }
}
