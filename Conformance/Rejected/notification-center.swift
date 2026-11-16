import SwiftUI

struct ContentView: View {
    var body: some View {
        Button("Post") {
            NotificationCenter.default.post(name: Notification.Name("x"), object: nil)
        }
    }
}
