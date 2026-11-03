import SwiftUI

struct Row: View {
    let title: String
    var detail = "none"

    var body: some View {
        HStack {
            Text(title)
            Text(detail)
        }
    }
}

struct ContentView: View {
    var body: some View {
        VStack {
            Row(title: "One")
            Row(title: "Two", detail: "more")
        }
    }
}
