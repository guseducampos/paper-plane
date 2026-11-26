import SwiftUI

struct ContentView: View {
    let flag = true

    var body: some View {
        VStack {
            flag ? Text("a") : Image(systemName: "star")
        }
    }
}
