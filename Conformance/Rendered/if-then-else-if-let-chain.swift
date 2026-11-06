import SwiftUI

struct Status: View {
    let isOffline: Bool
    let user: String?

    var body: some View {
        if isOffline {
            Text("Offline")
                .foregroundStyle(.red)
        } else if let user {
            Text("Signed in as \(user)")
        } else {
            Text("Signed out")
                .italic()
        }
    }
}

struct ContentView: View {
    var body: some View {
        VStack {
            Status(isOffline: true, user: "Ada")
            Status(isOffline: false, user: "Ada")
            Status(isOffline: false, user: nil)
        }
        .padding()
    }
}
