import SwiftUI

struct ContentView: View {
    @State private var isShowing = false
    var body: some View {
        Text("Main")
            .sheet(isPresented: $isShowing) {
                Text("Sheet")
            } label: {
                Text("Label")
            }
    }
}
