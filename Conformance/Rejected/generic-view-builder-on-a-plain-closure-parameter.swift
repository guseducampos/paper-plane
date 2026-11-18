import SwiftUI

struct Row: View {
    let title: String
    let action: () -> Void

    init(title: String, @ViewBuilder action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    var body: some View { Button(title, action: action) }
}

struct ContentView: View {
    var body: some View { Row(title: "a") { } }
}
