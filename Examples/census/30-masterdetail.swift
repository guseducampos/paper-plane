import SwiftUI

struct User: Identifiable, Hashable, Decodable {
    let id: Int
    let name: String
    let username: String
    let email: String
    let phone: String
}

struct UserDetail: View {
    let user: User

    var body: some View {
        Form {
            Section("Contact") {
                LabeledContent("Username", value: user.username)
                LabeledContent("Phone", value: user.phone)
                LabeledContent("Email", value: user.email)
            }
        }
        .navigationTitle(user.name)
    }
}

struct ContentView: View {
    @State private var users: [User] = []
    @State private var error: Error?
    @State private var selected: User?

    func loadUsers() async throws -> [User] {
        let url = URL(string: "https://jsonplaceholder.typicode.com/users")!
        let (data, _) = try await URLSession.shared.data(from: url)
        return try JSONDecoder().decode([User].self, from: data)
    }

    var body: some View {
        NavigationSplitView {
            List(users, selection: $selected) { user in
                NavigationLink(value: user) {
                    Text(user.name)
                }
            }
            .navigationTitle("Users")
            .refreshable {
                users = (try? await loadUsers()) ?? users
            }
        } detail: {
            if let selected {
                UserDetail(user: selected)
            } else {
                Text("Select a user").foregroundStyle(.secondary)
            }
        }
        .task {
            do {
                users = try await loadUsers()
            } catch {
                self.error = error
            }
        }
    }
}
