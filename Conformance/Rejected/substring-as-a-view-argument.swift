import SwiftUI

struct ContentView: View {
    let name = "star.fill"

    var body: some View {
        let short = name.prefix(4)
        Image(systemName: short)
    }
}
