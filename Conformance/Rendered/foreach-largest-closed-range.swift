import SwiftUI

struct ContentView: View {
    let top = 9223372036854775807

    var body: some View {
        VStack {
            ForEach(top...top, id: \.self) { _ in
                Text("row")
            }
        }
    }
}
