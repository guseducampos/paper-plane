import SwiftUI

struct Detail: View {
    let name: String

    var body: some View {
        Text("Detail for \(name)")
    }
}

struct ContentView: View {
    let names = ["Ada", "Grace"]

    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                NavigationLink("Plain title") {
                    Detail(name: "plain")
                }
                NavigationLink {
                    Detail(name: "labeled")
                } label: {
                    Label("With a label", systemImage: "star")
                }
                NavigationLink(destination: Detail(name: "argument")) {
                    Text("Destination argument")
                }
                ForEach(names, id: \.self) { name in
                    NavigationLink("Open \(name)") {
                        Detail(name: name)
                    }
                }
                HStack {
                    NavigationLink("Left") { Text("L") }
                    NavigationLink("Right") { Text("R") }
                }
            }
            .padding()
            .navigationTitle("Links")
        }
    }
}
