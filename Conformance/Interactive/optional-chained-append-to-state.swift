import SwiftUI

struct Draft {
    var title: String?
}

struct ContentView: View {
    @State private var name: String? = "a"
    @State private var draft = Draft(title: "t")
    @State private var parts: [Substring?] = ["x"]

    var body: some View {
        VStack {
            Text(name ?? "-")
            Text(draft.title ?? "-")
            Text(parts[0].map(String.init) ?? "-")
            Button("Grow") {
                name?.append("b")
                draft.title?.append(contentsOf: "!")
                parts[0]?.append("y")
                print(name ?? "-", draft.title ?? "-", parts)
            }
        }
        .padding()
    }
}
