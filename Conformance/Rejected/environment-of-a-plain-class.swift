import SwiftUI

final class Theme {
    let name = "plain"
}

struct ContentView: View {
    @Environment(Theme.self) private var theme

    var body: some View {
        Text(theme.name)
    }
}
