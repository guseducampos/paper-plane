import SwiftUI

@Observable
final class Session {
    var user = "guest"
}

struct Greeting: View {
    @Environment(Session.self) private var session: Session?

    var body: some View {
        Text("Hi \(session?.user ?? "nobody")")
    }
}

struct ContentView: View {
    @State private var session = Session()
    @State private var signedIn = false

    var body: some View {
        VStack {
            Greeting()
            if signedIn {
                Greeting().environment(session)
            }
            Button("Sign in") {
                signedIn = true
                session.user = "ana"
            }
        }
    }
}
