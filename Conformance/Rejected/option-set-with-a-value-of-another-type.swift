import SwiftUI

struct ContentView: View {
    let alignment: HorizontalAlignment = .leading

    var body: some View {
        Text("a").padding([.top, alignment])
    }
}
