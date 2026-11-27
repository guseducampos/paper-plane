import SwiftUI
import Capabilities

struct ContentView: View {
    @State private var fixes: [Location.Fix] = []

    var body: some View {
        List {
            ForEach(fixes) { fix in
                Text(fix.coordinate.latitude, format: .number)
            }
        }
    }
}
