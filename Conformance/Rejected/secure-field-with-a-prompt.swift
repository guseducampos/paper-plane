import SwiftUI

struct ContentView: View {
    @State private var value = ""

    var body: some View {
        SecureField("Password", text: $value, prompt: Text("Secret"))
    }
}
