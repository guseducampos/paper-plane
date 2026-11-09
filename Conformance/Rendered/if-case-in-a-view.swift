import SwiftUI

enum Load {
    case loading(Int)
    case failed(String)
    case done
}

struct Status: View {
    let state: Load

    var body: some View {
        if case .loading(let percent) = state, percent > 50 {
            Text("Almost there: \(percent)")
        } else if case .failed(let reason) = state {
            Text("Failed: \(reason)")
                .foregroundStyle(.red)
        } else if case .done = state {
            Text("Done")
                .bold()
        } else {
            Text("Starting")
        }
    }
}

struct ContentView: View {
    var body: some View {
        VStack {
            Status(state: .loading(80))
            Status(state: .loading(10))
            Status(state: .failed("offline"))
            Status(state: .done)
        }
        .padding()
    }
}
