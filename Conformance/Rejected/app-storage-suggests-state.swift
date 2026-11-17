import SwiftUI

struct ContentView: View {
    @AppStorage("currencyCode") private var currencyCode = "USD"

    var body: some View {
        Text(currencyCode)
    }
}
