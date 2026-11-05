import SwiftUI

struct ContentView: View {
    @State private var showsDetails = false

    var body: some View {
        VStack {
            Toggle("Show details", isOn: $showsDetails)
            if showsDetails {
                Text("Details are visible")
            }
        }
    }
}
