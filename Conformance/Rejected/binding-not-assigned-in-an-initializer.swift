import SwiftUI

struct Row: View {
    let title: String
    @Binding var isOn: Bool

    init(title: String) {
        self.title = title
    }

    var body: some View {
        Toggle(title, isOn: $isOn)
    }
}

struct ContentView: View {
    var body: some View {
        Row(title: "Row")
    }
}
