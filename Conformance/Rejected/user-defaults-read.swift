import SwiftUI

struct ContentView: View {
    var body: some View {
        Text(UserDefaults.standard.string(forKey: "name") ?? "none")
    }
}
