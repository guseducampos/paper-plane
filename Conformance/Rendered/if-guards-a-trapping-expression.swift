import SwiftUI

struct ContentView: View {
    let items = [1]

    var body: some View {
        VStack {
            if items.count > 3, items[3] == 0 {
                Text("no")
            }
            if items.count > 3 {
                Text("\(items[3])")
            } else {
                Text("ok")
            }
        }
    }
}
