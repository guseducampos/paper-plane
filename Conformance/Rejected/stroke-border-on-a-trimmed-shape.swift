import SwiftUI

struct ContentView: View {

    var body: some View {
        Circle().trim(from: 0, to: 0.5).strokeBorder(.red, lineWidth: 2)
    }
}
