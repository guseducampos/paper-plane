import SwiftUI

struct ContentView: View {
    var body: some View {
        Text(1500, format: .number.notation(.compactName))
    }
}
