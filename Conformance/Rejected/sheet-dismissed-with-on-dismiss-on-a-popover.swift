import SwiftUI

struct ContentView: View {
    @State private var isShowing = false
    var body: some View {
        Button("Info") { isShowing = true }
            .popover(isPresented: $isShowing, onDismiss: { }) {
                Text("Details")
            }
    }
}
