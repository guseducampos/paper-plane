import SwiftUI

struct ContentView: View {
    @State private var isEditing = false

    var body: some View {
        NavigationStack {
            Text("Body")
                .toolbar {
                    if isEditing {
                        ToolbarItem { Button("Done") { } }
                    }
                }
        }
    }
}
