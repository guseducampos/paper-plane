import SwiftUI

struct ContentView: View {
    @State private var isShowing = false
    var body: some View {
        Text("Main")
            .alert(isPresented: $isShowing) {
                Alert(title: Text("Old"))
            }
    }
}
