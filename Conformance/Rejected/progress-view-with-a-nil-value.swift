import SwiftUI

struct ContentView: View {
    let pending: Double? = nil

    var body: some View {
        ProgressView(value: pending)
    }
}
