import SwiftUI

struct ContentView: View {
    var body: some View {
        Rectangle()
            .frame(width: 80, height: 80)
            .onTapGesture(coordinateSpace: .global) { _ in }
    }
}
