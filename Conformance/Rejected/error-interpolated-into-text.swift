import SwiftUI

enum LoadError: Error {
    case offline
}

struct ContentView: View {
    @State private var failure: Error? = LoadError.offline

    var body: some View {
        if let failure {
            Text("Failed: \(failure)")
        }
    }
}
