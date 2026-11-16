import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            Text("Body")
                .toolbar {
                    ToolbarItem { Button("One") { } }
                    Button("Two") { }
                }
        }
    }
}
