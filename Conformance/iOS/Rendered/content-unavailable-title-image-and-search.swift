import SwiftUI

struct ContentView: View {
    let query = "plums"

    var body: some View {
        VStack(spacing: 0) {
            ContentUnavailableView("No Mail", systemImage: "tray", description: Text("New messages appear here."))
            ContentUnavailableView("Offline", systemImage: "wifi.slash")
            ContentUnavailableView.search(text: query)
            ContentUnavailableView.search
        }
    }
}
