import SwiftUI

struct ContentView: View {
    @State private var name = ""

    var body: some View {
        VStack {
            TextField("Name", text: Binding(get: { name }, set: { name = $0 }))
                .frame(width: 200)
            Text("Name \(name)")
        }
        .padding()
        .onChange(of: name) { old, new in
            print("name '\(old)' to '\(new)'")
        }
    }
}
