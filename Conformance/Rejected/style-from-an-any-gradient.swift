import SwiftUI

struct ContentView: View {
    var body: some View {
        Circle().fill(.linearGradient(Color.red.gradient, startPoint: .top, endPoint: .bottom))
    }
}
