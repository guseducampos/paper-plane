import SwiftUI

struct ContentView: View {
    @State private var zip = ""

    var body: some View {
        TextField("ZIP", text: $zip)
            .keyboardType(.numberPad)
    }
}
