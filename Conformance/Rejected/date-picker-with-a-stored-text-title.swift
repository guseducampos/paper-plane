import SwiftUI

struct ContentView: View {
    @State private var due = Date(timeIntervalSince1970: 0)
    let title = Text("Due")
    var body: some View {
        DatePicker(title, selection: $due)
    }
}
