import SwiftUI

struct ContentView: View {
    @State private var isShowing = false
    var body: some View {
        Button("Show") { isShowing = true }
            .sheet(isPresented: $isShowing) {
                Text("Sheet")
                    .presentationDetents([.medium])
            }
    }
}
