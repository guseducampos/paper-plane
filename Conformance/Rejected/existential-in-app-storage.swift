import SwiftUI

protocol Figure { var title: String { get } }

struct ContentView: View {
    @AppStorage("shape") private var shape: any Figure

    var body: some View {
        Text(shape.title)
    }
}
