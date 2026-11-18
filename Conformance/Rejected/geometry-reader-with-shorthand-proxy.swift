import SwiftUI

struct ContentView: View {
    var body: some View {
        GeometryReader {
            Text("width \($0.size.width)")
        }
    }
}
