import SwiftUI

struct ContentView: View {
    @State private var email = ""

    var body: some View {
        TextField("Email", text: $email)
            .textContentType(.emailAddress)
    }
}
