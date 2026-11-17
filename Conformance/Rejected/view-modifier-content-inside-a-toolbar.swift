import SwiftUI

struct InToolbar: ViewModifier {
    func body(content: Content) -> some View {
        Text("Body")
            .toolbar {
                ToolbarItem {
                    content
                }
            }
    }
}

struct ContentView: View {
    var body: some View {
        NavigationStack {
            Text("Item").modifier(InToolbar())
        }
    }
}
