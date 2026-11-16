import SwiftUI

struct ContentView: View {
    @State private var isShowing = true
    var body: some View {
        Text("Main")
            .inspector(isPresented: $isShowing) {
                Text("Details")
            }
    }
}
