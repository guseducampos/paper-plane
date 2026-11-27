import SwiftUI
import Capabilities

struct ContentView: View {
    @State private var fix: Location.Fix?

    var body: some View {
        if let fix {
            Text("\(fix)")
        } else {
            Text("Locating")
                .task { fix = try? await Location.current() }
        }
    }
}
