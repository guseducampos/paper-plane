import SwiftUI

struct ContentView: View {
    @State private var name = ""
    @State private var log: [String] = []

    var body: some View {
        VStack {
            TextField("Name", text: Binding(get: { name }, set: { name = $0 }))
                .frame(width: 200)
            if name.isEmpty {
                Text("Type a name")
                    .onDisappear {
                        log.append("hint gone")
                        print("hint gone")
                    }
            }
            Text(log.joined(separator: ", "))
        }
        .padding()
    }
}
