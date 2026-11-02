import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack { Text("a").toolbarTitleMenu { Text("Sign in") } }
    }
}
