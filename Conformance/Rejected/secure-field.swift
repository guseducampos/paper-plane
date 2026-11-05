import SwiftUI

struct ContentView: View {
    @State private var password = ""

    var body: some View {
        SecureField("Password", text: $password)
    }
}
