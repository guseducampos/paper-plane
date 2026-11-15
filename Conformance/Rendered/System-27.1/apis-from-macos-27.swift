import SwiftUI

struct ContentView: View {
    @State private var name = "a"

    var body: some View {
        VStack(spacing: 12) {
            Text("Container")
                .padding()
                .swipeActionsContainer()
            TextField("Bordered", text: $name)
                .textFieldStyle(.bordered)
                .textInputBorderShape(.capsule)
            TextField("Rounded", text: $name)
                .textInputBorderShape(.roundedRectangle)
            Text("Margins")
                .contentMargins(for: .container)
            ArrangementView {
                Text("Primary")
            } secondary: {
                Text("Secondary")
            }
            .frame(width: 200, height: 80)
        }
        .padding()
    }
}
