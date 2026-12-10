import SwiftUI

struct ContentView: View {
    @State private var x = 0.0

    var body: some View {
        Rectangle()
            .frame(width: 100, height: 100)
            .onTapGesture { location in x = location.x }
    }
}
