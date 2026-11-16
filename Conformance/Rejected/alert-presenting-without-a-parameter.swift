import SwiftUI

struct ContentView: View {
    @State private var isShowing = false
    @State private var name: String? = "a"
    var body: some View {
        Text("Main")
            .alert("Delete?", isPresented: $isShowing, presenting: name) {
                Button("OK") { }
            }
    }
}
