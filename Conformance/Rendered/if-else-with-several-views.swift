import SwiftUI

struct ContentView: View {
    let count = 2

    var body: some View {
        VStack {
            if count > 5 {
                Text("Many")
            } else if count > 1 {
                Text("Some")
                Text("Really")
            } else {
                Text("Few")
            }
        }
    }
}
