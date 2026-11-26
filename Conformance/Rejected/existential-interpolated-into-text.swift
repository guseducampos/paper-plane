import SwiftUI

protocol Figure { var title: String { get } }
struct Square: Figure { var title: String { "s" } }

struct ContentView: View {
    let shape: any Figure = Square()

    var body: some View {
        Text("\(shape)")
    }
}
