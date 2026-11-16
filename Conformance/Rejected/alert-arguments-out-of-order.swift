import SwiftUI

struct ContentView: View {
    @State private var showing = false
    @State private var name: String? = "file"
    var body: some View {
        Text("a")
            .alert("Delete?", presenting: name, isPresented: $showing) { value in
                Button("Delete \(value)") { }
            }
    }
}
