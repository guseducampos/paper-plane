import SwiftUI

enum LoadError: Error {
    case offline
}

struct ContentView: View {
    @State private var value = 0

    var body: some View {
        Text("\(value)")
            .task {
                value = try await load()
            }
    }

    func load() async throws -> Int {
        throw LoadError.offline
    }
}
