import SwiftUI

extension View {
    func previewed(isPresented: Binding<Bool>) -> some View {
        Button("Preview") { isPresented.wrappedValue = true }
            .popover(isPresented: isPresented) {
                self
            }
    }
}

struct ContentView: View {
    @State private var showsPreview = false

    var body: some View {
        Text("Draft").previewed(isPresented: $showsPreview)
    }
}
