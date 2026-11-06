import SwiftUI

enum Load {
    case loading
    case loaded([String])
    case failed(String, Int)
}

struct Panel: View {
    let state: Load

    var body: some View {
        switch state {
        case .loading:
            Text("Loading")
                .italic()
        case .loaded(let names):
            VStack {
                ForEach(names, id: \.self) { name in
                    Text(name)
                }
            }
        case .failed(let message, let code) where code >= 500:
            Text("Server: \(message)")
                .foregroundStyle(.red)
        case .failed(let message, _):
            Text("Error: \(message)")
        }
    }
}

struct ContentView: View {
    var body: some View {
        VStack {
            Panel(state: .loading)
            Panel(state: .loaded(["A", "B"]))
            Panel(state: .failed("down", 503))
            Panel(state: .failed("missing", 404))
        }
        .padding()
    }
}
