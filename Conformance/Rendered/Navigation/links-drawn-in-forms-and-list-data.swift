import SwiftUI

struct ContentView: View {
    let names = ["Ada", "Grace", "Linus"]

    var body: some View {
        NavigationStack {
            VStack {
                List(names, id: \.self) { name in
                    NavigationLink(name) { Text(name) }
                }
                .frame(height: 120)
                Form {
                    NavigationLink("In a form") { Text("F") }
                    Toggle("Plain toggle", isOn: .constant(true))
                }
            }
        }
        .frame(width: 320, height: 260)
    }
}
