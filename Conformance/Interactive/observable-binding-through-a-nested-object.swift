import SwiftUI

@Observable
final class Profile {
    var name = "Ana"
}

@Observable
final class Account {
    var profile = Profile()
}

struct ContentView: View {
    @State private var account = Account()

    var body: some View {
        @Bindable var account = account
        VStack {
            TextField("Name", text: $account.profile.name)
            Text("Hello \(account.profile.name)")
        }
        .frame(width: 200)
    }
}
