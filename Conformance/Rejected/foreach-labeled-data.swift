import SwiftUI

let names = ["Ada"]

struct ContentView: View {
    var body: some View {
        VStack {
            ForEach(data: names, id: \.self) { name in
                Text(name)
            }
        }
    }
}
