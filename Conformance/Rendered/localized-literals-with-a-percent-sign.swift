import SwiftUI

struct ContentView: View {
    let resource: LocalizedStringResource = "100% sure"
    let key: LocalizedStringKey = "50% off %d"
    var body: some View {
        VStack {
            Text(resource)
            Text(key)
            Button(resource) {}
        }
        .padding()
    }
}
