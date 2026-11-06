import SwiftUI

let names = ["Ada"]

struct ContentView: View {
    var body: some View {
        VStack {
            ForEach(names, id: \.self) { (name: String) in
                Text(name)
            }
        }
    }
}
