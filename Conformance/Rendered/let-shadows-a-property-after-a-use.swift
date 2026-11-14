import SwiftUI

struct ContentView: View {
    let title = "A"
    var body: some View {
        VStack {
            Text(title)
            let title = "B"
            Text(title)
        }
    }
}
